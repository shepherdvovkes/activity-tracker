#!/usr/bin/env python3
"""
Simple Activity Tracker - Basic Version

A simplified activity monitoring system that focuses on keystroke tracking
without requiring complex macOS framework dependencies.
"""

import os
import sys
import time
import json
import hashlib
import logging
import threading
import queue
from datetime import datetime, timedelta
from typing import Dict, List, Optional, Any
from dataclasses import dataclass, asdict
from pathlib import Path

# Third-party imports
import psycopg2
import psycopg2.extras
from pynput import keyboard
from pynput.keyboard import Key, KeyCode
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Configure logging
def setup_logging():
    """Configure comprehensive logging for the application."""
    log_dir = Path("logs")
    log_dir.mkdir(exist_ok=True)
    
    log_file = os.getenv("LOG_FILE", "logs/app.log")
    log_level = getattr(logging, os.getenv("LOG_LEVEL", "INFO"))
    
    logging.basicConfig(
        level=log_level,
        format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
        handlers=[
            logging.FileHandler(log_file),
            logging.StreamHandler(sys.stdout)
        ]
    )
    
    return logging.getLogger(__name__)

logger = setup_logging()

@dataclass
class KeystrokeData:
    """Data class for keystroke records."""
    workstation_id: str
    keystrokes: str
    timestamp: datetime
    buffer_id: str

@dataclass
class SystemEvent:
    """Data class for system events."""
    workstation_id: str
    event_type: str
    event_data: str
    timestamp: datetime

class DatabaseManager:
    """Manages secure database connections and operations."""
    
    def __init__(self):
        self.connection = None
        self.connect()
        self.setup_tables()
    
    def connect(self):
        """Establish secure database connection."""
        try:
            self.connection = psycopg2.connect(
                host=os.getenv("POSTGRES_HOST", "localhost"),
                port=os.getenv("POSTGRES_PORT", "5433"),  # Updated port
                database=os.getenv("POSTGRES_DB", "activity_tracker"),
                user=os.getenv("POSTGRES_USER", "activity_user"),
                password=os.getenv("POSTGRES_PASSWORD")
            )
            self.connection.autocommit = False
            logger.info("Database connection established successfully")
        except Exception as e:
            logger.error(f"Database connection failed: {e}")
            raise
    
    def setup_tables(self):
        """Create necessary database tables if they don't exist."""
        try:
            with self.connection.cursor() as cursor:
                # Keystroke log table
                cursor.execute("""
                    CREATE TABLE IF NOT EXISTS keystroke_log (
                        id SERIAL PRIMARY KEY,
                        workstation_id VARCHAR(50) NOT NULL,
                        keystrokes TEXT NOT NULL,
                        timestamp TIMESTAMP NOT NULL,
                        buffer_id VARCHAR(100) NOT NULL,
                        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                    )
                """)
                
                # System events table
                cursor.execute("""
                    CREATE TABLE IF NOT EXISTS system_events (
                        id SERIAL PRIMARY KEY,
                        workstation_id VARCHAR(50) NOT NULL,
                        event_type VARCHAR(50) NOT NULL,
                        event_data TEXT,
                        timestamp TIMESTAMP NOT NULL,
                        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                    )
                """)
                
                # Create indexes for better performance
                cursor.execute("""
                    CREATE INDEX IF NOT EXISTS idx_keystroke_workstation 
                    ON keystroke_log(workstation_id, timestamp)
                """)
                
                cursor.execute("""
                    CREATE INDEX IF NOT EXISTS idx_system_events_workstation 
                    ON system_events(workstation_id, timestamp)
                """)
                
                self.connection.commit()
                logger.info("Database tables setup completed")
                
        except Exception as e:
            logger.error(f"Database setup failed: {e}")
            self.connection.rollback()
            raise
    
    def insert_keystroke_data(self, keystroke: KeystrokeData):
        """Insert keystroke data record."""
        try:
            with self.connection.cursor() as cursor:
                cursor.execute("""
                    INSERT INTO keystroke_log 
                    (workstation_id, keystrokes, timestamp, buffer_id)
                    VALUES (%s, %s, %s, %s)
                """, (
                    keystroke.workstation_id,
                    keystroke.keystrokes,
                    keystroke.timestamp,
                    keystroke.buffer_id
                ))
                self.connection.commit()
        except Exception as e:
            logger.error(f"Failed to insert keystroke data: {e}")
            self.connection.rollback()
            raise
    
    def insert_system_event(self, event: SystemEvent):
        """Insert system event record."""
        try:
            with self.connection.cursor() as cursor:
                cursor.execute("""
                    INSERT INTO system_events 
                    (workstation_id, event_type, event_data, timestamp)
                    VALUES (%s, %s, %s, %s)
                """, (
                    event.workstation_id,
                    event.event_type,
                    event.event_data,
                    event.timestamp
                ))
                self.connection.commit()
        except Exception as e:
            logger.error(f"Failed to insert system event: {e}")
            self.connection.rollback()
            raise
    
    def close(self):
        """Close database connection."""
        if self.connection:
            self.connection.close()
            logger.info("Database connection closed")

class KeystrokeLogger(threading.Thread):
    """Thread for logging keystrokes with buffering."""
    
    def __init__(self, db_manager: DatabaseManager, task_queue: queue.Queue):
        super().__init__()
        self.db_manager = db_manager
        self.task_queue = task_queue
        self.running = True
        self.keystroke_buffer = []
        self.buffer_start_time = None
        self.workspace_id = os.getenv("WORKSTATION_ID", "unknown")
        self.buffer_interval = float(os.getenv("KEYSTROKE_BUFFER_INTERVAL", "5"))
        
    def run(self):
        """Main keystroke logging loop."""
        logger.info("Keystroke logger started")
        
        # Start keyboard listener
        with keyboard.Listener(on_press=self.on_key_press) as listener:
            while self.running:
                try:
                    self.check_buffer_flush()
                    time.sleep(0.1)  # Small sleep to prevent CPU overuse
                except Exception as e:
                    logger.error(f"Keystroke logger error: {e}")
                    time.sleep(1)
            
            listener.stop()
        
        # Flush any remaining keystrokes
        self.flush_buffer()
        logger.info("Keystroke logger stopped")
    
    def on_key_press(self, key):
        """Handle key press events."""
        try:
            if not self.running:
                return False  # Stop listener
            
            # Convert key to string representation
            key_str = self.key_to_string(key)
            if key_str:
                self.keystroke_buffer.append(key_str)
                
                # Start buffer timer if not already started
                if not self.buffer_start_time:
                    self.buffer_start_time = datetime.now()
                
                logger.debug(f"Key pressed: {key_str}")
            
        except Exception as e:
            logger.error(f"Error handling key press: {e}")
        
        return True  # Continue listening
    
    def key_to_string(self, key):
        """Convert key object to string representation."""
        try:
            if isinstance(key, KeyCode):
                return key.char if key.char else f"<{key}>"
            elif isinstance(key, Key):
                return f"<{key.name}>"
            else:
                return str(key)
        except Exception as e:
            logger.error(f"Error converting key to string: {e}")
            return None
    
    def check_buffer_flush(self):
        """Check if buffer should be flushed based on time or size."""
        if not self.buffer_start_time or not self.keystroke_buffer:
            return
        
        current_time = datetime.now()
        time_elapsed = (current_time - self.buffer_start_time).total_seconds()
        
        # Flush if time interval reached or buffer is large
        if time_elapsed >= self.buffer_interval or len(self.keystroke_buffer) >= 100:
            self.flush_buffer()
    
    def flush_buffer(self):
        """Flush keystroke buffer to database."""
        if not self.keystroke_buffer:
            return
        
        try:
            # Create keystroke data
            keystroke_data = KeystrokeData(
                workstation_id=self.workspace_id,
                keystrokes=''.join(self.keystroke_buffer),
                timestamp=datetime.now(),
                buffer_id=f"buffer_{int(time.time())}"
            )
            
            # Add to task queue for database writer
            self.task_queue.put(("keystroke", keystroke_data))
            
            logger.debug(f"Flushed keystroke buffer: {len(self.keystroke_buffer)} keys")
            
            # Reset buffer
            self.keystroke_buffer = []
            self.buffer_start_time = None
            
        except Exception as e:
            logger.error(f"Error flushing keystroke buffer: {e}")
    
    def stop(self):
        """Stop the keystroke logger."""
        self.running = False

class SystemMonitor(threading.Thread):
    """Thread for monitoring basic system events."""
    
    def __init__(self, db_manager: DatabaseManager, task_queue: queue.Queue):
        super().__init__()
        self.db_manager = db_manager
        self.task_queue = task_queue
        self.running = True
        self.workspace_id = os.getenv("WORKSTATION_ID", "unknown")
        self.check_interval = float(os.getenv("SYSTEM_CHECK_INTERVAL", "30"))
        
    def run(self):
        """Main system monitoring loop."""
        logger.info("System monitor started")
        
        while self.running:
            try:
                self.check_system_status()
                time.sleep(self.check_interval)
            except Exception as e:
                logger.error(f"System monitor error: {e}")
                time.sleep(5)  # Wait before retrying
        
        logger.info("System monitor stopped")
    
    def check_system_status(self):
        """Check basic system status."""
        try:
            # Record system uptime
            uptime = self.get_system_uptime()
            
            event = SystemEvent(
                workstation_id=self.workspace_id,
                event_type="system_uptime",
                event_data=f"Uptime: {uptime}",
                timestamp=datetime.now()
            )
            
            # Add to task queue for database writer
            self.task_queue.put(("system_event", event))
            
            logger.debug(f"System uptime: {uptime}")
            
        except Exception as e:
            logger.error(f"Error checking system status: {e}")
    
    def get_system_uptime(self):
        """Get system uptime."""
        try:
            with open('/proc/uptime', 'r') as f:
                uptime_seconds = float(f.readline().split()[0])
                return str(timedelta(seconds=uptime_seconds))
        except:
            # Fallback for macOS
            try:
                import subprocess
                result = subprocess.run(['uptime'], capture_output=True, text=True)
                return result.stdout.strip()
            except:
                return "Unknown"
    
    def stop(self):
        """Stop the system monitor."""
        self.running = False

class DatabaseWriter(threading.Thread):
    """Dedicated thread for database operations."""
    
    def __init__(self, db_manager: DatabaseManager, task_queue: queue.Queue):
        super().__init__()
        self.db_manager = db_manager
        self.task_queue = task_queue
        self.running = True
        
    def run(self):
        """Main database writing loop."""
        logger.info("Database writer started")
        
        while self.running:
            try:
                # Get task from queue with timeout
                try:
                    task_type, data = self.task_queue.get(timeout=1)
                    self.process_task(task_type, data)
                    self.task_queue.task_done()
                except queue.Empty:
                    continue
                    
            except Exception as e:
                logger.error(f"Database writer error: {e}")
                time.sleep(1)
        
        logger.info("Database writer stopped")
    
    def process_task(self, task_type: str, data: Any):
        """Process different types of database tasks."""
        try:
            if task_type == "keystroke":
                self.db_manager.insert_keystroke_data(data)
            elif task_type == "system_event":
                self.db_manager.insert_system_event(data)
            else:
                logger.warning(f"Unknown task type: {task_type}")
                
        except Exception as e:
            logger.error(f"Error processing {task_type} task: {e}")
    
    def stop(self):
        """Stop the database writer."""
        self.running = False

class SimpleActivityTracker:
    """Main activity tracking coordinator."""
    
    def __init__(self):
        self.db_manager = None
        self.task_queue = queue.Queue()
        self.threads = []
        self.running = False
        
    def start(self):
        """Start all tracking threads."""
        try:
            logger.info("Starting Simple Activity Tracker...")
            
            # Initialize database manager
            self.db_manager = DatabaseManager()
            
            # Create and start threads
            self.threads = [
                KeystrokeLogger(self.db_manager, self.task_queue),
                SystemMonitor(self.db_manager, self.task_queue),
                DatabaseWriter(self.db_manager, self.task_queue)
            ]
            
            # Start all threads
            for thread in self.threads:
                thread.start()
            
            self.running = True
            logger.info("Simple Activity Tracker started successfully")
            
            # Main loop
            try:
                while self.running:
                    time.sleep(1)
            except KeyboardInterrupt:
                logger.info("Received interrupt signal, shutting down...")
                self.stop()
                
        except Exception as e:
            logger.error(f"Failed to start Simple Activity Tracker: {e}")
            self.stop()
            raise
    
    def stop(self):
        """Stop all tracking threads."""
        logger.info("Stopping Simple Activity Tracker...")
        self.running = False
        
        # Stop all threads
        for thread in self.threads:
            if hasattr(thread, 'stop'):
                thread.stop()
        
        # Wait for threads to finish
        for thread in self.threads:
            thread.join(timeout=5)
        
        # Close database connection
        if self.db_manager:
            self.db_manager.close()
        
        logger.info("Simple Activity Tracker stopped")

def main():
    """Main entry point."""
    try:
        # Validate environment
        required_env_vars = [
            "POSTGRES_USER", "POSTGRES_PASSWORD", "POSTGRES_DB",
            "WORKSTATION_ID"
        ]
        
        missing_vars = [var for var in required_env_vars if not os.getenv(var)]
        if missing_vars:
            logger.error(f"Missing required environment variables: {missing_vars}")
            sys.exit(1)
        
        # Create and start tracker
        tracker = SimpleActivityTracker()
        tracker.start()
        
    except Exception as e:
        logger.error(f"Application failed to start: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()

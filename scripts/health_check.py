#!/usr/bin/env python3
"""
Activity Tracker Health Monitoring Script

This script provides comprehensive health monitoring for the activity tracking system,
checking database connectivity, replication status, agent threads, and system resources.
"""

import os
import sys
import time
import psycopg2
import subprocess
import threading
from datetime import datetime, timedelta
from typing import Dict, List, Optional, Any
from dataclasses import dataclass
from pathlib import Path

# Add project root to path
sys.path.insert(0, str(Path(__file__).parent.parent))

from dotenv import load_dotenv

# Load environment variables
load_dotenv()

@dataclass
class HealthCheck:
    """Data class for health check results."""
    component: str
    status: str  # 'healthy', 'warning', 'error'
    message: str
    timestamp: datetime
    details: Optional[Dict[str, Any]] = None

class HealthMonitor:
    """Comprehensive health monitoring for the activity tracking system."""
    
    def __init__(self):
        self.checks: List[HealthCheck] = []
        self.db_connection = None
        
    def run_all_checks(self) -> List[HealthCheck]:
        """Run all health checks and return results."""
        print("=== Activity Tracker Health Check ===")
        print(f"Timestamp: {datetime.now()}")
        print()
        
        # Run all health checks
        self.check_environment()
        self.check_encrypted_volume()
        self.check_database_connection()
        self.check_database_tables()
        self.check_replication_status()
        self.check_agent_process()
        self.check_system_resources()
        self.check_vpn_connectivity()
        
        return self.checks
    
    def check_environment(self):
        """Check environment configuration."""
        try:
            required_vars = [
                'POSTGRES_USER', 'POSTGRES_PASSWORD', 'POSTGRES_DB',
                'WORKSTATION_ID', 'VOLUME_ENCRYPTION_PASSWORD'
            ]
            
            missing_vars = []
            for var in required_vars:
                if not os.getenv(var):
                    missing_vars.append(var)
            
            if missing_vars:
                self.add_check('environment', 'error', 
                              f"Missing environment variables: {missing_vars}")
            else:
                self.add_check('environment', 'healthy', 
                              "All required environment variables are set")
                
        except Exception as e:
            self.add_check('environment', 'error', f"Environment check failed: {e}")
    
    def check_encrypted_volume(self):
        """Check encrypted volume status."""
        try:
            volume_name = "activity_data"
            mount_point = f"/Volumes/{volume_name}"
            disk_image_path = f"./encrypted_volumes/{volume_name}.dmg"
            
            # Check if disk image exists
            if not os.path.exists(disk_image_path):
                self.add_check('encrypted_volume', 'error', 
                              f"Disk image not found: {disk_image_path}")
                return
            
            # Check if volume is mounted
            if not os.path.ismount(mount_point):
                self.add_check('encrypted_volume', 'warning', 
                              f"Volume not mounted at {mount_point}")
                return
            
            # Check PostgreSQL data directory
            pg_data_dir = f"{mount_point}/postgresql_data"
            if not os.path.exists(pg_data_dir):
                self.add_check('encrypted_volume', 'warning', 
                              f"PostgreSQL data directory not found: {pg_data_dir}")
                return
            
            # Check disk space
            statvfs = os.statvfs(mount_point)
            free_space_gb = (statvfs.f_frsize * statvfs.f_bavail) / (1024**3)
            
            if free_space_gb < 1:
                self.add_check('encrypted_volume', 'warning', 
                              f"Low disk space: {free_space_gb:.2f} GB free")
            else:
                self.add_check('encrypted_volume', 'healthy', 
                              f"Volume mounted and healthy ({free_space_gb:.2f} GB free)")
                
        except Exception as e:
            self.add_check('encrypted_volume', 'error', f"Volume check failed: {e}")
    
    def check_database_connection(self):
        """Check database connectivity."""
        try:
            self.db_connection = psycopg2.connect(
                host=os.getenv("POSTGRES_HOST", "localhost"),
                port=os.getenv("POSTGRES_PORT", "5432"),
                database=os.getenv("POSTGRES_DB", "activity_tracker"),
                user=os.getenv("POSTGRES_USER", "activity_user"),
                password=os.getenv("POSTGRES_PASSWORD")
            )
            
            with self.db_connection.cursor() as cursor:
                cursor.execute("SELECT version();")
                version = cursor.fetchone()[0]
                
            self.add_check('database_connection', 'healthy', 
                          f"Database connected successfully - {version.split(',')[0]}")
            
        except Exception as e:
            self.add_check('database_connection', 'error', 
                          f"Database connection failed: {e}")
    
    def check_database_tables(self):
        """Check database tables and data."""
        if not self.db_connection:
            self.add_check('database_tables', 'error', 
                          "Cannot check tables - no database connection")
            return
        
        try:
            with self.db_connection.cursor() as cursor:
                # Check if tables exist
                cursor.execute("""
                    SELECT table_name 
                    FROM information_schema.tables 
                    WHERE table_schema = 'public' 
                    AND table_name IN ('application_activity', 'keystroke_log', 'clipboard_log')
                """)
                
                existing_tables = [row[0] for row in cursor.fetchall()]
                expected_tables = ['application_activity', 'keystroke_log', 'clipboard_log']
                missing_tables = set(expected_tables) - set(existing_tables)
                
                if missing_tables:
                    self.add_check('database_tables', 'error', 
                                  f"Missing tables: {missing_tables}")
                    return
                
                # Check recent data
                cursor.execute("""
                    SELECT 
                        (SELECT COUNT(*) FROM application_activity WHERE start_time > NOW() - INTERVAL '1 hour') as app_count,
                        (SELECT COUNT(*) FROM keystroke_log WHERE timestamp > NOW() - INTERVAL '1 hour') as key_count,
                        (SELECT COUNT(*) FROM clipboard_log WHERE timestamp > NOW() - INTERVAL '1 hour') as clip_count
                """)
                
                app_count, key_count, clip_count = cursor.fetchone()
                
                details = {
                    'recent_app_sessions': app_count,
                    'recent_keystroke_buffers': key_count,
                    'recent_clipboard_entries': clip_count
                }
                
                if app_count == 0 and key_count == 0:
                    self.add_check('database_tables', 'warning', 
                                  "No recent activity data found", details)
                else:
                    self.add_check('database_tables', 'healthy', 
                                  f"Tables exist with recent data", details)
                    
        except Exception as e:
            self.add_check('database_tables', 'error', f"Table check failed: {e}")
    
    def check_replication_status(self):
        """Check PostgreSQL replication status."""
        if not self.db_connection:
            self.add_check('replication', 'error', 
                          "Cannot check replication - no database connection")
            return
        
        try:
            with self.db_connection.cursor() as cursor:
                # Check replication slots
                cursor.execute("""
                    SELECT slot_name, active, restart_lsn, confirmed_flush_lsn
                    FROM pg_replication_slots
                    WHERE slot_name LIKE '%_slot'
                """)
                
                slots = cursor.fetchall()
                
                if not slots:
                    self.add_check('replication', 'warning', 
                                  "No replication slots found")
                    return
                
                active_slots = [slot for slot in slots if slot[1]]  # slot[1] is active
                
                if not active_slots:
                    self.add_check('replication', 'warning', 
                                  "No active replication slots")
                else:
                    details = {
                        'total_slots': len(slots),
                        'active_slots': len(active_slots),
                        'slot_names': [slot[0] for slot in slots]
                    }
                    self.add_check('replication', 'healthy', 
                                  f"Replication active ({len(active_slots)}/{len(slots)} slots)", 
                                  details)
                    
        except Exception as e:
            self.add_check('replication', 'error', f"Replication check failed: {e}")
    
    def check_agent_process(self):
        """Check if the activity tracking agent is running."""
        try:
            # Check for Python process running the agent
            result = subprocess.run(
                ['pgrep', '-f', 'advanced_tracker.py'],
                capture_output=True,
                text=True
            )
            
            if result.returncode == 0:
                pids = result.stdout.strip().split('\n')
                self.add_check('agent_process', 'healthy', 
                              f"Agent running (PID: {', '.join(pids)})")
            else:
                self.add_check('agent_process', 'error', 
                              "Activity tracking agent not running")
                
        except Exception as e:
            self.add_check('agent_process', 'error', f"Agent check failed: {e}")
    
    def check_system_resources(self):
        """Check system resource usage."""
        try:
            # Check CPU usage
            cpu_result = subprocess.run(
                ['top', '-l', '1', '-n', '0'],
                capture_output=True,
                text=True
            )
            
            # Check memory usage
            memory_result = subprocess.run(
                ['vm_stat'],
                capture_output=True,
                text=True
            )
            
            # Check disk usage
            disk_result = subprocess.run(
                ['df', '-h', '/Volumes/activity_data'],
                capture_output=True,
                text=True
            )
            
            details = {
                'cpu_info': cpu_result.stdout[:200] + "..." if len(cpu_result.stdout) > 200 else cpu_result.stdout,
                'memory_info': memory_result.stdout[:200] + "..." if len(memory_result.stdout) > 200 else memory_result.stdout,
                'disk_info': disk_result.stdout
            }
            
            self.add_check('system_resources', 'healthy', 
                          "System resources check completed", details)
            
        except Exception as e:
            self.add_check('system_resources', 'error', f"Resource check failed: {e}")
    
    def check_vpn_connectivity(self):
        """Check VPN connectivity to central server."""
        try:
            central_server = os.getenv("CENTRAL_SERVER_IP")
            if not central_server:
                self.add_check('vpn_connectivity', 'warning', 
                              "CENTRAL_SERVER_IP not configured")
                return
            
            # Check if VPN interface exists
            vpn_interface = os.getenv("VPN_INTERFACE", "tun0")
            result = subprocess.run(
                ['ifconfig', vpn_interface],
                capture_output=True,
                text=True
            )
            
            if result.returncode != 0:
                self.add_check('vpn_connectivity', 'error', 
                              f"VPN interface {vpn_interface} not found")
                return
            
            # Try to ping central server
            ping_result = subprocess.run(
                ['ping', '-c', '3', '-W', '5', central_server],
                capture_output=True,
                text=True
            )
            
            if ping_result.returncode == 0:
                self.add_check('vpn_connectivity', 'healthy', 
                              f"VPN connected to {central_server}")
            else:
                self.add_check('vpn_connectivity', 'error', 
                              f"Cannot reach central server {central_server}")
                
        except Exception as e:
            self.add_check('vpn_connectivity', 'error', f"VPN check failed: {e}")
    
    def add_check(self, component: str, status: str, message: str, details: Optional[Dict] = None):
        """Add a health check result."""
        check = HealthCheck(
            component=component,
            status=status,
            message=message,
            timestamp=datetime.now(),
            details=details
        )
        self.checks.append(check)
        
        # Print status with color coding
        status_icon = {
            'healthy': '✓',
            'warning': '⚠',
            'error': '✗'
        }.get(status, '?')
        
        print(f"{status_icon} {component}: {message}")
    
    def print_summary(self):
        """Print a summary of all health checks."""
        print("\n=== Health Check Summary ===")
        
        status_counts = {}
        for check in self.checks:
            status_counts[check.status] = status_counts.get(check.status, 0) + 1
        
        for status in ['healthy', 'warning', 'error']:
            count = status_counts.get(status, 0)
            icon = {'healthy': '✓', 'warning': '⚠', 'error': '✗'}[status]
            print(f"{icon} {status.capitalize()}: {count}")
        
        print(f"\nTotal checks: {len(self.checks)}")
        
        # Show errors and warnings
        issues = [check for check in self.checks if check.status in ['warning', 'error']]
        if issues:
            print("\n=== Issues Found ===")
            for issue in issues:
                print(f"• {issue.component}: {issue.message}")
    
    def close(self):
        """Close database connection."""
        if self.db_connection:
            self.db_connection.close()

def main():
    """Main entry point for health monitoring."""
    monitor = HealthMonitor()
    
    try:
        checks = monitor.run_all_checks()
        monitor.print_summary()
        
        # Exit with error code if any critical issues
        error_count = len([check for check in checks if check.status == 'error'])
        if error_count > 0:
            sys.exit(1)
            
    except KeyboardInterrupt:
        print("\nHealth check interrupted.")
        sys.exit(1)
    except Exception as e:
        print(f"Health check failed: {e}")
        sys.exit(1)
    finally:
        monitor.close()

if __name__ == "__main__":
    main()

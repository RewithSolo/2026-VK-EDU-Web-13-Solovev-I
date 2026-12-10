"""
Gunicorn configuration file.
Runs the main Django application with 2 worker processes.
"""

# Server socket
bind = "127.0.0.1:9000"

# Worker processes
workers = 2
worker_class = "sync"

# Logging
accesslog = "-"
errorlog = "-"
loglevel = "info"

# Process naming
proc_name = "askme_pupkin"

# Server mechanics
daemon = False
pidfile = None
umask = 0
user = None
group = None
tmp_upload_dir = None

# Max requests
max_requests = 1000
max_requests_jitter = 50

# Timeouts
timeout = 30
keepalive = 2

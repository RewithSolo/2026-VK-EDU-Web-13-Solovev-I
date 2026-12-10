#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

WORK_DIR="/Users/rewithflow/Desktop/web_technologies"
cd "$WORK_DIR"

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Starting Performance Testing${NC}"
echo -e "${YELLOW}========================================${NC}"

# Kill any existing processes
echo -e "${YELLOW}Stopping existing services...${NC}"
pkill -f "gunicorn" || true
pkill -f "nginx" || true
sleep 1

# Start gunicorn servers
echo -e "${YELLOW}Starting Gunicorn servers...${NC}"

# Main Django app on 9000
gunicorn --config "configs/gunicorn_config.py" application.wsgi:application &
GUNICORN_MAIN_PID=$!
echo -e "${GREEN}✓ Main Gunicorn started (PID: $GUNICORN_MAIN_PID)${NC}"

# Parameters display on 9001
gunicorn --bind 127.0.0.1:9001 --workers 2 "wsgi.params_wsgi:application" &
GUNICORN_PARAMS_PID=$!
echo -e "${GREEN}✓ Params Gunicorn started (PID: $GUNICORN_PARAMS_PID)${NC}"

# Dynamic content on 9002
gunicorn --bind 127.0.0.1:9002 --workers 2 "wsgi.dynamic_wsgi:application" &
GUNICORN_DYNAMIC_PID=$!
echo -e "${GREEN}✓ Dynamic Gunicorn started (PID: $GUNICORN_DYNAMIC_PID)${NC}"

sleep 2

# Start nginx
echo -e "${YELLOW}Starting Nginx...${NC}"
nginx -c "configs/nginx_macos.conf" -p /tmp/nginx 2>/dev/null
NGINX_PID=$!
echo -e "${GREEN}✓ Nginx started (listening on port 8080)${NC}"

sleep 2

# Verify services are running
echo -e "\n${YELLOW}Verifying services...${NC}"
curl -s http://localhost:9000/ > /dev/null && echo -e "${GREEN}✓ Django app on :9000${NC}" || echo -e "${RED}✗ Django app on :9000${NC}"
curl -s http://localhost:9001/ > /dev/null && echo -e "${GREEN}✓ Params app on :9001${NC}" || echo -e "${RED}✗ Params app on :9001${NC}"
curl -s http://localhost:9002/ > /dev/null && echo -e "${GREEN}✓ Dynamic app on :9002${NC}" || echo -e "${RED}✗ Dynamic app on :9002${NC}"
curl -s http://localhost:8080/sample.html > /dev/null && echo -e "${GREEN}✓ Nginx on :8080${NC}" || echo -e "${RED}✗ Nginx on :8080${NC}"

echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Running Performance Tests${NC}"
echo -e "${YELLOW}========================================${NC}"

# Test parameters: 100 requests, 10 concurrent
NUM_REQUESTS=100
CONCURRENCY=10

# Create results file
RESULTS_FILE="$WORK_DIR/tests/performance_results.txt"
> "$RESULTS_FILE"

echo "Performance Test Results" >> "$RESULTS_FILE"
echo "========================" >> "$RESULTS_FILE"
echo "Date: $(date)" >> "$RESULTS_FILE"
echo "" >> "$RESULTS_FILE"
echo "Test Parameters: $NUM_REQUESTS requests, $CONCURRENCY concurrent" >> "$RESULTS_FILE"
echo "" >> "$RESULTS_FILE"

# Test 1: Static file through nginx directly
echo -e "\n${YELLOW}Test 1: Static file through nginx${NC}"
echo "Test 1: Static file through nginx" >> "$RESULTS_FILE"
echo "Command: ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:8080/sample.html" >> "$RESULTS_FILE"
ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:8080/sample.html >> "$RESULTS_FILE" 2>&1
echo "" >> "$RESULTS_FILE"

# Test 2: Static file through gunicorn directly
echo -e "\n${YELLOW}Test 2: Static file through gunicorn (dynamic app)${NC}"
echo "Test 2: Static file through gunicorn (dynamic app)" >> "$RESULTS_FILE"
echo "Command: ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:9002/" >> "$RESULTS_FILE"
ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:9002/ >> "$RESULTS_FILE" 2>&1
echo "" >> "$RESULTS_FILE"

# Test 3: Dynamic content through gunicorn directly
echo -e "\n${YELLOW}Test 3: Parameters through gunicorn${NC}"
echo "Test 3: Parameters through gunicorn" >> "$RESULTS_FILE"
echo "Command: ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:9001/?test=value" >> "$RESULTS_FILE"
ab -n $NUM_REQUESTS -c $CONCURRENCY "http://localhost:9001/?test=value" >> "$RESULTS_FILE" 2>&1
echo "" >> "$RESULTS_FILE"

# Test 4: Dynamic content through nginx proxy (without cache)
echo -e "\n${YELLOW}Test 4: Dynamic content through nginx proxy (no cache)${NC}"
echo "Test 4: Dynamic content through nginx proxy (no cache)" >> "$RESULTS_FILE"
echo "Command: ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:8080/dynamic" >> "$RESULTS_FILE"
ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:8080/dynamic >> "$RESULTS_FILE" 2>&1
echo "" >> "$RESULTS_FILE"

# Test 5: Dynamic content through nginx proxy (with cache)
echo -e "\n${YELLOW}Test 5: Dynamic content through nginx proxy (with cache)${NC}"
echo "Test 5: Dynamic content through nginx proxy (with cache)" >> "$RESULTS_FILE"
echo "Command: ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:8080/" >> "$RESULTS_FILE"
ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:8080/ >> "$RESULTS_FILE" 2>&1
echo "" >> "$RESULTS_FILE"

echo -e "\n${GREEN}✓ Tests completed! Results saved to: $RESULTS_FILE${NC}"

# Display summary
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test Summary${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""
echo "1. Static through nginx: $(grep 'Requests per second' $RESULTS_FILE | sed -n '1p')"
echo "2. Dynamic through gunicorn (8002): $(grep 'Requests per second' $RESULTS_FILE | sed -n '2p')"
echo "3. Parameters through gunicorn (8001): $(grep 'Requests per second' $RESULTS_FILE | sed -n '3p')"
echo "4. Dynamic through nginx proxy (no cache): $(grep 'Requests per second' $RESULTS_FILE | sed -n '4p')"
echo "5. Dynamic through nginx proxy (cache): $(grep 'Requests per second' $RESULTS_FILE | sed -n '5p')"
echo ""

echo -e "${YELLOW}Services are still running. To stop them, run:${NC}"
echo "pkill -f 'gunicorn'"
echo "nginx -s quit -c $(pwd)/nginx_macos.conf"

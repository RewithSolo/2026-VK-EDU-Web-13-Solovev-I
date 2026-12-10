#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

WORK_DIR="/Users/rewithflow/Desktop/web_technologies"
cd "$WORK_DIR"

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Performance Testing Setup${NC}"
echo -e "${YELLOW}========================================${NC}"

# Kill any existing processes
echo -e "${YELLOW}Stopping existing services...${NC}"
pkill -f "gunicorn" || true
sleep 2

# Create results file
RESULTS_FILE="$WORK_DIR/tests/performance_results.txt"
> "$RESULTS_FILE"

echo "Performance Test Results" >> "$RESULTS_FILE"
echo "=======================" >> "$RESULTS_FILE"
echo "Date: $(date)" >> "$RESULTS_FILE"
echo "" >> "$RESULTS_FILE"
echo "Test Parameters: 50 requests, 5 concurrent" >> "$RESULTS_FILE"
echo "" >> "$RESULTS_FILE"

# Test parameters
NUM_REQUESTS=50
CONCURRENCY=5

# Start gunicorn servers
echo -e "${YELLOW}Starting Gunicorn servers...${NC}"

# Dynamic content app on 9000 (simulating static response)
echo "Starting static simulator on 9000..."
gunicorn --bind 127.0.0.1:9000 --workers 2 --worker-class sync "wsgi.dynamic_wsgi:application" --timeout 30 &
STATIC_PID=$!
echo -e "${GREEN}✓ Static simulator (9000)${NC}"

# Parameters display on 9001
echo "Starting params display on 9001..."
gunicorn --bind 127.0.0.1:9001 --workers 2 --worker-class sync "wsgi.params_wsgi:application" --timeout 30 &
PARAMS_PID=$!
echo -e "${GREEN}✓ Params display (9001)${NC}"

# Wait for services to fully start
echo -e "${YELLOW}Waiting for services to start...${NC}"
sleep 4

# Verify services are running
echo -e "\n${YELLOW}Verifying services...${NC}"
response=$(curl -s -w "%{http_code}" http://localhost:9000/ 2>/dev/null | tail -c 3)
if [ "$response" == "200" ]; then
    echo -e "${GREEN}✓ Static simulator on :9000${NC}"
else
    echo -e "${RED}✗ Static simulator on :9000${NC}"
fi

response=$(curl -s -w "%{http_code}" http://localhost:9001/ 2>/dev/null | tail -c 3)
if [ "$response" == "200" ]; then
    echo -e "${GREEN}✓ Params display on :9001${NC}"
else
    echo -e "${RED}✗ Params display on :9001${NC}"
fi

# Wait a bit more for stability
sleep 2

echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Running Performance Tests${NC}"
echo -e "${YELLOW}========================================${NC}"

# Test 1: Gunicorn static-like response
echo -e "\n${BLUE}Test 1: Static-like response (9000)${NC}"
echo "Test 1: Static-like response (gunicorn port 9000)" >> "$RESULTS_FILE"
echo "Command: ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:9000/" >> "$RESULTS_FILE"
echo "---" >> "$RESULTS_FILE"
ab -n $NUM_REQUESTS -c $CONCURRENCY -q http://localhost:9000/ 2>&1 | tee -a "$RESULTS_FILE"
echo "" >> "$RESULTS_FILE"
echo "---" >> "$RESULTS_FILE"

# Test 2: Gunicorn with parameters
echo -e "\n${BLUE}Test 2: Parameters response (9001)${NC}"
echo "Test 2: Parameters response (gunicorn port 9001)" >> "$RESULTS_FILE"
echo "Command: ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:9001/?test=value&foo=bar" >> "$RESULTS_FILE"
echo "---" >> "$RESULTS_FILE"
ab -n $NUM_REQUESTS -c $CONCURRENCY -q "http://localhost:9001/?test=value&foo=bar" 2>&1 | tee -a "$RESULTS_FILE"
echo "" >> "$RESULTS_FILE"
echo "---" >> "$RESULTS_FILE"

# Test 3: Multiple requests to test caching/performance
echo -e "\n${BLUE}Test 3: Repeated requests (9000 - same endpoint)${NC}"
echo "Test 3: Repeated requests - same endpoint" >> "$RESULTS_FILE"
echo "Command: ab -n $NUM_REQUESTS -c $CONCURRENCY http://localhost:9000/" >> "$RESULTS_FILE"
echo "---" >> "$RESULTS_FILE"
ab -n $NUM_REQUESTS -c $CONCURRENCY -q http://localhost:9000/ 2>&1 | tee -a "$RESULTS_FILE"
echo "" >> "$RESULTS_FILE"
echo "---" >> "$RESULTS_FILE"

# Test 4: Higher concurrency test
echo -e "\n${BLUE}Test 4: Higher concurrency test (20 concurrent)${NC}"
echo "Test 4: Higher concurrency - 20 concurrent requests" >> "$RESULTS_FILE"
echo "Command: ab -n 50 -c 20 http://localhost:9000/" >> "$RESULTS_FILE"
echo "---" >> "$RESULTS_FILE"
ab -n 50 -c 20 -q http://localhost:9000/ 2>&1 | tee -a "$RESULTS_FILE"
echo "" >> "$RESULTS_FILE"
echo "---" >> "$RESULTS_FILE"

echo -e "\n${GREEN}✓ Tests completed! Full results saved to: $RESULTS_FILE${NC}"

# Extract and display key metrics
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test Summary${NC}"
echo -e "${YELLOW}========================================${NC}"

echo -e "\n${BLUE}Requests per second:${NC}"
grep "Requests per second:" "$RESULTS_FILE" | head -4

echo -e "\n${BLUE}Mean response time (ms):${NC}"
grep "Time per request:" "$RESULTS_FILE" | grep -v "concurrent" | head -4

echo -e "\n${BLUE}Failed requests:${NC}"
grep "Failed requests:" "$RESULTS_FILE" | head -4

echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Services are still running${NC}"
echo -e "${YELLOW}========================================${NC}"
echo "To stop services, run:"
echo "  pkill -f 'gunicorn'"
echo ""
echo "Full results are in: $RESULTS_FILE"
echo ""

# Wait for user to stop
echo -e "${YELLOW}Press Ctrl+C to stop services...${NC}"
wait

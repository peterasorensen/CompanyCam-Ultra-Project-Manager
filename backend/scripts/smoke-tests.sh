#!/bin/bash

###############################################################################
# smoke-tests.sh - Post-deployment smoke tests
#
# Usage: ./smoke-tests.sh [environment]
# Example: ./smoke-tests.sh dev
###############################################################################

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
ENVIRONMENT=${1:-dev}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$(dirname "$SCRIPT_DIR")"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
TEST_RESULTS_FILE="${BACKEND_DIR}/logs/smoke-test-${ENVIRONMENT}-${TIMESTAMP}.json"

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Create logs directory
mkdir -p "${BACKEND_DIR}/logs"

log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✓ $1${NC}"
}

log_error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ✗ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] ⚠ $1${NC}"
}

# Initialize test results
init_test_results() {
    cat > "$TEST_RESULTS_FILE" <<EOF
{
  "environment": "$ENVIRONMENT",
  "timestamp": "$TIMESTAMP",
  "tests": []
}
EOF
}

# Record test result
record_test() {
    local test_name=$1
    local status=$2
    local message=$3
    local duration=${4:-0}

    TOTAL_TESTS=$((TOTAL_TESTS + 1))

    if [[ "$status" == "passed" ]]; then
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        FAILED_TESTS=$((FAILED_TESTS + 1))
    fi

    # Append to test results file
    jq ".tests += [{\"name\": \"$test_name\", \"status\": \"$status\", \"message\": \"$message\", \"duration\": $duration}]" \
        "$TEST_RESULTS_FILE" > "${TEST_RESULTS_FILE}.tmp" && mv "${TEST_RESULTS_FILE}.tmp" "$TEST_RESULTS_FILE"
}

# Get API endpoint
get_api_endpoint() {
    log "Retrieving API endpoint..."

    API_ENDPOINT=$(aws ssm get-parameter \
        --name "/companycam/${ENVIRONMENT}/api/endpoint" \
        --query 'Parameter.Value' \
        --output text 2>/dev/null || echo "")

    if [[ -z "$API_ENDPOINT" ]]; then
        log_error "API endpoint not found in Parameter Store"
        export API_ENDPOINT="https://api-${ENVIRONMENT}.companycam.com"
        log_warning "Using default API endpoint: $API_ENDPOINT"
    else
        log_success "API endpoint: $API_ENDPOINT"
    fi

    export API_ENDPOINT
}

# Test 1: Health check endpoint
test_health_check() {
    log "Testing health check endpoint..."
    START_TIME=$(date +%s)

    RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "${API_ENDPOINT}/health" || echo "000")

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    if [[ "$RESPONSE" == "200" ]]; then
        log_success "Health check: PASSED"
        record_test "health_check" "passed" "Health endpoint returned 200" "$DURATION"
    else
        log_error "Health check: FAILED (HTTP $RESPONSE)"
        record_test "health_check" "failed" "Health endpoint returned $RESPONSE" "$DURATION"
    fi
}

# Test 2: Database connectivity
test_database_connectivity() {
    log "Testing database connectivity..."
    START_TIME=$(date +%s)

    RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "${API_ENDPOINT}/health/db" || echo "000")

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    if [[ "$RESPONSE" == "200" ]]; then
        log_success "Database connectivity: PASSED"
        record_test "database_connectivity" "passed" "Database is accessible" "$DURATION"
    else
        log_error "Database connectivity: FAILED (HTTP $RESPONSE)"
        record_test "database_connectivity" "failed" "Database check returned $RESPONSE" "$DURATION"
    fi
}

# Test 3: Authentication service
test_auth_service() {
    log "Testing authentication service..."
    START_TIME=$(date +%s)

    # Try to get a token with test credentials
    RESPONSE=$(curl -s -X POST "${API_ENDPOINT}/auth/login" \
        -H "Content-Type: application/json" \
        -d '{"email":"test@companycam.com","password":"test123"}' \
        -w "\n%{http_code}" || echo -e "\n000")

    HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
    BODY=$(echo "$RESPONSE" | head -n-1)

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    # Accept both 200 (success) and 401 (unauthorized) as the service is working
    if [[ "$HTTP_CODE" == "200" ]] || [[ "$HTTP_CODE" == "401" ]]; then
        log_success "Authentication service: PASSED"
        record_test "auth_service" "passed" "Auth service is responding" "$DURATION"
    else
        log_error "Authentication service: FAILED (HTTP $HTTP_CODE)"
        record_test "auth_service" "failed" "Auth service returned $HTTP_CODE" "$DURATION"
    fi
}

# Test 4: S3 bucket accessibility
test_s3_buckets() {
    log "Testing S3 bucket accessibility..."
    START_TIME=$(date +%s)

    BUCKET_NAME="companycam-photos-${ENVIRONMENT}"

    if aws s3 ls "s3://${BUCKET_NAME}" > /dev/null 2>&1; then
        log_success "S3 bucket access: PASSED"
        record_test "s3_buckets" "passed" "S3 bucket is accessible" "$(($(date +%s) - START_TIME))"
    else
        log_error "S3 bucket access: FAILED"
        record_test "s3_buckets" "failed" "Cannot access S3 bucket" "$(($(date +%s) - START_TIME))"
    fi
}

# Test 5: Lambda function health
test_lambda_functions() {
    log "Testing Lambda functions..."
    START_TIME=$(date +%s)

    FUNCTIONS=(
        "companycam-${ENVIRONMENT}-auth-service"
        "companycam-${ENVIRONMENT}-project-service"
        "companycam-${ENVIRONMENT}-photo-service"
    )

    LAMBDA_FAILURES=0

    for function_name in "${FUNCTIONS[@]}"; do
        if aws lambda get-function --function-name "$function_name" > /dev/null 2>&1; then
            log_success "Lambda function exists: $function_name"
        else
            log_error "Lambda function missing: $function_name"
            LAMBDA_FAILURES=$((LAMBDA_FAILURES + 1))
        fi
    done

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    if [[ $LAMBDA_FAILURES -eq 0 ]]; then
        record_test "lambda_functions" "passed" "All Lambda functions exist" "$DURATION"
    else
        record_test "lambda_functions" "failed" "$LAMBDA_FAILURES Lambda functions missing" "$DURATION"
    fi
}

# Test 6: API Gateway endpoints
test_api_gateway() {
    log "Testing API Gateway endpoints..."
    START_TIME=$(date +%s)

    ENDPOINTS=(
        "/projects"
        "/photos"
        "/users"
    )

    ENDPOINT_FAILURES=0

    for endpoint in "${ENDPOINTS[@]}"; do
        # OPTIONS request should always work (CORS preflight)
        RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" -X OPTIONS "${API_ENDPOINT}${endpoint}" || echo "000")

        if [[ "$RESPONSE" == "200" ]] || [[ "$RESPONSE" == "204" ]]; then
            log_success "API endpoint accessible: $endpoint"
        else
            log_error "API endpoint failed: $endpoint (HTTP $RESPONSE)"
            ENDPOINT_FAILURES=$((ENDPOINT_FAILURES + 1))
        fi
    done

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    if [[ $ENDPOINT_FAILURES -eq 0 ]]; then
        record_test "api_gateway" "passed" "All API endpoints accessible" "$DURATION"
    else
        record_test "api_gateway" "failed" "$ENDPOINT_FAILURES endpoints failed" "$DURATION"
    fi
}

# Test 7: CloudWatch logs
test_cloudwatch_logs() {
    log "Testing CloudWatch Logs..."
    START_TIME=$(date +%s)

    LOG_GROUP="/aws/lambda/companycam-${ENVIRONMENT}-auth-service"

    if aws logs describe-log-groups --log-group-name-prefix "$LOG_GROUP" | grep -q "$LOG_GROUP"; then
        log_success "CloudWatch Logs: PASSED"
        record_test "cloudwatch_logs" "passed" "Log groups exist" "$(($(date +%s) - START_TIME))"
    else
        log_error "CloudWatch Logs: FAILED"
        record_test "cloudwatch_logs" "failed" "Log groups missing" "$(($(date +%s) - START_TIME))"
    fi
}

# Test 8: DynamoDB tables
test_dynamodb_tables() {
    log "Testing DynamoDB tables..."
    START_TIME=$(date +%s)

    TABLES=(
        "companycam-${ENVIRONMENT}-sessions"
        "companycam-${ENVIRONMENT}-cache"
    )

    TABLE_FAILURES=0

    for table_name in "${TABLES[@]}"; do
        if aws dynamodb describe-table --table-name "$table_name" > /dev/null 2>&1; then
            log_success "DynamoDB table exists: $table_name"
        else
            log_warning "DynamoDB table missing: $table_name"
            TABLE_FAILURES=$((TABLE_FAILURES + 1))
        fi
    done

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    if [[ $TABLE_FAILURES -eq 0 ]]; then
        record_test "dynamodb_tables" "passed" "All DynamoDB tables exist" "$DURATION"
    else
        record_test "dynamodb_tables" "failed" "$TABLE_FAILURES tables missing" "$DURATION"
    fi
}

# Test 9: RDS instance status
test_rds_instance() {
    log "Testing RDS instance..."
    START_TIME=$(date +%s)

    DB_INSTANCE="companycam-${ENVIRONMENT}"

    STATUS=$(aws rds describe-db-instances \
        --db-instance-identifier "$DB_INSTANCE" \
        --query 'DBInstances[0].DBInstanceStatus' \
        --output text 2>/dev/null || echo "not-found")

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    if [[ "$STATUS" == "available" ]]; then
        log_success "RDS instance: PASSED (status: $STATUS)"
        record_test "rds_instance" "passed" "RDS instance is available" "$DURATION"
    else
        log_error "RDS instance: FAILED (status: $STATUS)"
        record_test "rds_instance" "failed" "RDS instance status: $STATUS" "$DURATION"
    fi
}

# Test 10: Secrets Manager
test_secrets_manager() {
    log "Testing Secrets Manager..."
    START_TIME=$(date +%s)

    SECRET_NAME="companycam/${ENVIRONMENT}/database/credentials"

    if aws secretsmanager get-secret-value --secret-id "$SECRET_NAME" > /dev/null 2>&1; then
        log_success "Secrets Manager: PASSED"
        record_test "secrets_manager" "passed" "Secrets are accessible" "$(($(date +%s) - START_TIME))"
    else
        log_error "Secrets Manager: FAILED"
        record_test "secrets_manager" "failed" "Cannot access secrets" "$(($(date +%s) - START_TIME))"
    fi
}

# Generate test report
generate_report() {
    log "Generating test report..."

    # Add summary to results
    jq ".summary = {\"total\": $TOTAL_TESTS, \"passed\": $PASSED_TESTS, \"failed\": $FAILED_TESTS}" \
        "$TEST_RESULTS_FILE" > "${TEST_RESULTS_FILE}.tmp" && mv "${TEST_RESULTS_FILE}.tmp" "$TEST_RESULTS_FILE"

    # Upload results to S3
    aws s3 cp "$TEST_RESULTS_FILE" \
        "s3://companycam-test-results-${ENVIRONMENT}/smoke-tests/${TIMESTAMP}.json" || true

    log_success "Test report saved: $TEST_RESULTS_FILE"
}

# Display summary
display_summary() {
    echo ""
    log "=========================================="
    log "SMOKE TEST SUMMARY"
    log "=========================================="
    log "Total Tests: $TOTAL_TESTS"
    log_success "Passed: $PASSED_TESTS"
    if [[ $FAILED_TESTS -gt 0 ]]; then
        log_error "Failed: $FAILED_TESTS"
    else
        log "Failed: $FAILED_TESTS"
    fi
    log "=========================================="
    echo ""
}

# Main test flow
main() {
    log "=========================================="
    log "Running Smoke Tests"
    log "Environment: $ENVIRONMENT"
    log "Timestamp: $TIMESTAMP"
    log "=========================================="

    init_test_results
    get_api_endpoint

    # Run all tests
    test_health_check
    test_database_connectivity
    test_auth_service
    test_s3_buckets
    test_lambda_functions
    test_api_gateway
    test_cloudwatch_logs
    test_dynamodb_tables
    test_rds_instance
    test_secrets_manager

    generate_report
    display_summary

    # Exit with error if any tests failed
    if [[ $FAILED_TESTS -gt 0 ]]; then
        log_error "Some smoke tests failed!"
        exit 1
    else
        log_success "All smoke tests passed!"
        exit 0
    fi
}

main "$@"

#!/bin/bash
set -e

# Default values
REGION="ap-northeast-1"
FUNCTION_NAME="alexa-dify"
MEMORY_SIZE=128
TIMEOUT=30
ROLE_NAME="alexa-dify-lambda-role"
ENV_VARS=""

# Display usage information
function show_usage {
    echo "Usage: $0 [options]"
    echo "Options:"
    echo "  -r, --region REGION       AWS region (default: ap-northeast-1)"
    echo "  -f, --function FUNCTION   Lambda function name (default: alexa-dify)"
    echo "  -m, --memory MEMORY       Lambda memory size in MB (default: 128)"
    echo "  -t, --timeout TIMEOUT     Lambda timeout in seconds (default: 30)"
    echo "  -o, --role ROLE           IAM role name (default: alexa-dify-lambda-role)"
    echo "  -e, --env ENV_VARS        Lambda environment variables (default: empty)"
    echo "  -h, --help                Show this help message"
    exit 1
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    key="$1"
    case $key in
        -r|--region)
            REGION="$2"
            shift 2
            ;;
        -f|--function)
            FUNCTION_NAME="$2"
            shift 2
            ;;
        -m|--memory)
            MEMORY_SIZE="$2"
            shift 2
            ;;
        -t|--timeout)
            TIMEOUT="$2"
            shift 2
            ;;
        -o|--role)
            ROLE_NAME="$2"
            shift 2
            ;;
        -e|--env)
            ENV_VARS="$2"
            shift 2
            ;;
        -h|--help)
            show_usage
            ;;
        *)
            echo "Unknown option: $1"
            show_usage
            ;;
    esac
done

# Get AWS account ID
echo "Getting AWS account ID..."
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
if [ $? -ne 0 ]; then
    echo "Error: Failed to get AWS account ID. Make sure AWS CLI is configured correctly."
    exit 1
fi

# ECR repository name (same as function name)
ECR_REPOSITORY="${FUNCTION_NAME}"
ECR_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com/${ECR_REPOSITORY}"

echo "=== Configuration ==="
echo "Region:        $REGION"
echo "Function Name: $FUNCTION_NAME"
echo "Memory Size:   $MEMORY_SIZE MB"
echo "Timeout:       $TIMEOUT seconds"
echo "Role Name:     $ROLE_NAME"
echo "ECR URI:       $ECR_URI"
echo "Environment Variables: $ENV_VARS"
echo "===================="

# Create IAM role for Lambda if it doesn't exist
echo "Checking if IAM role exists..."
if ! aws iam get-role --role-name $ROLE_NAME > /dev/null 2>&1; then
    echo "Creating IAM role $ROLE_NAME..."
    
    # Create trust policy document
    cat > trust-policy.json << EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

    # Create the role
    aws iam create-role \
        --role-name $ROLE_NAME \
        --assume-role-policy-document file://trust-policy.json

    # Attach basic Lambda execution policy
    aws iam attach-role-policy \
        --role-name $ROLE_NAME \
        --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
    
    # Clean up
    rm trust-policy.json
    
    # Wait for role to propagate
    echo "Waiting for IAM role to propagate..."
    sleep 10
fi

# Get role ARN
ROLE_ARN=$(aws iam get-role --role-name $ROLE_NAME --query 'Role.Arn' --output text)
echo "Using role ARN: $ROLE_ARN"

# Create ECR repository if it doesn't exist
echo "Checking if ECR repository exists..."
if ! aws ecr describe-repositories --repository-names $ECR_REPOSITORY --region $REGION > /dev/null 2>&1; then
    echo "Creating ECR repository $ECR_REPOSITORY..."
    aws ecr create-repository --repository-name $ECR_REPOSITORY --region $REGION
fi

# Build Docker image
echo "Building Docker image..."
docker build --platform linux/x86_64 -t $FUNCTION_NAME .

# Log in to ECR
echo "Logging in to ECR..."
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ECR_URI

# Tag and push image to ECR
echo "Tagging and pushing image to ECR..."
docker tag $FUNCTION_NAME:latest $ECR_URI:latest
docker push $ECR_URI:latest

# Wait for image to be available
echo "Waiting for image to be available in ECR..."
sleep 10

# Function to check if image exists in ECR
function check_image_exists {
    local repository=$1
    local tag=$2
    local region=$3
    
    aws ecr describe-images \
        --repository-name "$repository" \
        --image-ids imageTag="$tag" \
        --region "$region" > /dev/null 2>&1
    return $?
}

# Wait for image to be fully available in ECR
echo "Verifying image availability in ECR..."
while ! check_image_exists "$ECR_REPOSITORY" "latest" "$REGION"; do
    echo "Waiting for image to be available..."
    sleep 5
done
echo "Image is now available in ECR"

# Function to check Lambda function state
function check_function_state {
    local function_name=$1
    local region=$2
    local state
    state=$(aws lambda get-function --function-name "$function_name" --region "$region" --query 'Configuration.State' --output text)
    echo "$state"
}

# Function to check Lambda function last update status
function check_update_status {
    local function_name=$1
    local region=$2
    local status
    status=$(aws lambda get-function --function-name "$function_name" --region "$region" --query 'Configuration.LastUpdateStatus' --output text)
    echo "$status"
}

# Function to wait for Lambda to be ready
function wait_for_lambda_ready {
    local function_name=$1
    local region=$2
    local state
    local update_status
    
    echo "Waiting for Lambda function to be ready..."
    while true; do
        state=$(check_function_state "$function_name" "$region")
        update_status=$(check_update_status "$function_name" "$region")
        
        if [ "$state" = "Active" ] && [ "$update_status" = "Successful" ]; then
            echo "Lambda function is ready"
            break
        fi
        echo "Current state: $state, Update status: $update_status"
        sleep 5
    done
}

# Check if Lambda function exists
echo "Checking if Lambda function exists..."
if aws lambda get-function --function-name $FUNCTION_NAME --region $REGION > /dev/null 2>&1; then
    # Update existing function
    echo "Updating existing Lambda function..."
    aws lambda update-function-code \
        --function-name $FUNCTION_NAME \
        --image-uri $ECR_URI:latest \
        --region $REGION
    
    # Wait for the code update to complete
    wait_for_lambda_ready "$FUNCTION_NAME" "$REGION"
    
    # Update function configuration
    aws lambda update-function-configuration \
        --function-name $FUNCTION_NAME \
        --memory-size $MEMORY_SIZE \
        --timeout $TIMEOUT \
        --region $REGION
    
    # Wait for the configuration update to complete
    wait_for_lambda_ready "$FUNCTION_NAME" "$REGION"

    # Update Lambda function environment variables
    echo "Updating Lambda function environment variables..."
    aws lambda update-function-configuration \
        --function-name $FUNCTION_NAME \
        --environment "Variables={$ENV_VARS}" \
        --region $REGION
else
    # Create new function
    echo "Creating new Lambda function..."
    aws lambda create-function \
        --function-name $FUNCTION_NAME \
        --package-type Image \
        --code ImageUri=$ECR_URI:latest \
        --role $ROLE_ARN \
        --memory-size $MEMORY_SIZE \
        --timeout $TIMEOUT \
        --region $REGION
    
    # Wait for the function creation to complete
    wait_for_lambda_ready "$FUNCTION_NAME" "$REGION"

    # Update Lambda function environment variables
    echo "Updating Lambda function environment variables..."
    aws lambda update-function-configuration \
        --function-name $FUNCTION_NAME \
        --environment "Variables={$ENV_VARS}" \
        --region $REGION
fi

echo "Lambda function deployment complete!"
echo "Function ARN: $(aws lambda get-function --function-name $FUNCTION_NAME --region $REGION --query 'Configuration.FunctionArn' --output text)"
echo ""
echo "Next steps:"
echo "1. Go to the Alexa Developer Console (https://developer.amazon.com/alexa/console/ask)"
echo "2. Create or update your skill"
echo "3. In the 'Endpoint' section, select 'AWS Lambda ARN' and paste the Function ARN"
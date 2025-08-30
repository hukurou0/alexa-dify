FROM python:3.13-slim

WORKDIR /app

# Copy requirements first to leverage Docker cache
COPY pyproject.toml uv.lock ./

# Install dependencies
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir ask-sdk-core>=1.19.0 awslambdaric requests

# Copy the Lambda function code
COPY lambda_function.py ./lambda_function.py
COPY front.json ./

# Set environment variables
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

# AWS Lambda uses the CMD to specify the handler
CMD ["python", "-m", "awslambdaric", "lambda_function.lambda_handler"]

# For local testing, you can use:
# ENTRYPOINT ["python", "lambda_function.py"]
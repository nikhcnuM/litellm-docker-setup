FROM python:3.11-slim

WORKDIR /app

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    && rm -rf /var/lib/apt/lists/*

# Install LiteLLM and requirements
RUN pip install --no-cache-dir litellm[proxy] python-dotenv

# Create logs directory
RUN mkdir -p /app/logs /app/cache

# Copy config
COPY litellm_config.yaml /app/config.yaml

# Expose ports
EXPOSE 8000 4000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Run LiteLLM proxy
CMD ["litellm", "--config", "/app/config.yaml", "--port", "8000"]

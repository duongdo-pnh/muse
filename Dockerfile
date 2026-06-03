# Use PyTorch 2.0.1 with CUDA 11.7 development base image
FROM pytorch/pytorch:2.0.1-cuda11.7-cudnn8-devel

# Set non-interactive frontend and shell
SHELL ["/bin/bash", "-c"]
ENV DEBIAN_FRONTEND=noninteractive

# Set environment variables for Python and Gradio
ENV PYTHONUNBUFFERED=1 \
    GRADIO_SERVER_NAME="0.0.0.0" \
    GRADIO_SERVER_PORT=7860

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    git \
    ffmpeg \
    libgl1-mesa-glx \
    libglib2.0-0 \
    libportaudio2 \
    ca-certificates \
    curl \
    && update-ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Set working directory inside container
WORKDIR /workspace

# Copy requirements file first to utilize Docker layer caching
COPY requirements.txt /workspace/

# Upgrade pip, setuptools, wheel and install core Python dependencies
RUN pip install --no-cache-dir --upgrade pip setuptools wheel && \
    pip install --no-cache-dir -r requirements.txt

# Install gdown, and pre-install chumpy with disabled build isolation
# to prevent PEP 517 build errors where chumpy attempts to import pip in an isolated environment
RUN pip install --no-cache-dir gdown && \
    pip install --no-cache-dir chumpy --no-build-isolation

# Install MMLab packages (mim, mmengine, mmcv, mmdet, mmpose)
# openmim is used to install compatible pre-compiled versions
RUN pip install --no-cache-dir -U openmim && \
    mim install mmengine && \
    mim install "mmcv==2.0.1" && \
    mim install "mmdet==3.1.0" && \
    mim install "mmpose==1.1.0"

# Copy the rest of the workspace files
COPY . /workspace/

# Ensure entrypoint and inference scripts are executable
RUN chmod +x /workspace/docker-entrypoint.sh /workspace/download_weights.sh /workspace/inference.sh

# Expose port for Gradio Web UI
EXPOSE 7860

# Set entrypoint to run GPU & weights check before starting
ENTRYPOINT ["/workspace/docker-entrypoint.sh"]

# Default command to run the Gradio application
CMD ["python", "app.py", "--ip", "0.0.0.0", "--port", "7860", "--use_float16"]

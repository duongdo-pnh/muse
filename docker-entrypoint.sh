#!/bin/bash
set -e

echo "========================================= "
echo "=== Starting MuseTalk Docker Container ==="
echo "========================================= "

# Check GPU status inside PyTorch
echo "--> Checking GPU availability inside PyTorch..."
python -c "
import torch
print('CUDA Available:', torch.cuda.is_available())
if torch.cuda.is_available():
    print('GPU Device Name:', torch.cuda.get_device_name(0))
    print('GPU Count:', torch.cuda.device_count())
else:
    print('⚠️ WARNING: CUDA is NOT available in PyTorch!')
    print('   Please check your docker-compose.yml configuration and GPU drivers.')
"

# Check if all critical model checkpoints exist in the mounted volume
MISSING_CHECKPOINT=0
for file in "./models/musetalkV15/unet.pth" "./models/dwpose/dw-ll_ucoco_384.pth" "./models/syncnet/latentsync_syncnet.pt" "./models/face-parse-bisent/79999_iter.pth"; do
    if [ ! -f "$file" ]; then
        MISSING_CHECKPOINT=1
        break
    fi
done

if [ "$MISSING_CHECKPOINT" -eq 1 ]; then
    echo "⚠️  Some required model checkpoints are missing in `./models` directory!"
    echo "--> Running download_weights.sh automatically to download/resume them..."
    bash ./download_weights.sh
else
    echo "✅ Pretrained model checkpoints found successfully."
fi

# Execute the default CMD (app.py)
echo "--> Launching MuseTalk..."
exec "$@"

#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="${HOME}/work/dlproject"
VENV_DIR="${PROJECT_DIR}/.venv"

cd "${PROJECT_DIR}"

if [ ! -d "${VENV_DIR}" ]; then
  python3 -m venv "${VENV_DIR}"
fi

source "${VENV_DIR}/bin/activate"

echo "== Python =="
python --version
python -m pip --version || true

echo
echo "== Upgrade packaging tools =="
python -m ensurepip --upgrade || true
python -m pip install --upgrade pip setuptools wheel

echo
echo "== Remove stable TensorFlow/Keras packages =="
python -m pip uninstall -y tensorflow tensorflow-cpu tensorflow-io-gcs-filesystem keras keras-nightly tf-keras tf-nightly || true

echo
echo "== Install tf-nightly CUDA package set =="
python -m pip install --upgrade "tf-nightly[and-cuda]"
python -m pip install --upgrade keras-tuner scikit-learn pandas numpy matplotlib seaborn joblib jupyter ipykernel

echo
echo "== Register Jupyter kernel =="
python -m ipykernel install --user --name dlproject-tf-nightly-gpu --display-name "dlproject TF Nightly GPU (WSL)"

echo
echo "== Installed GPU-related packages =="
python -m pip list | grep -E "tensorflow|tf-nightly|keras|nvidia|cuda|cudnn|triton" || true

echo
echo "== Copy latest helper files from Windows project if available =="
if [ -f /mnt/c/work/dlproject/check_tf_gpu.py ]; then
  cp /mnt/c/work/dlproject/check_tf_gpu.py "${PROJECT_DIR}/check_tf_gpu.py" || true
fi
if [ -f /mnt/c/work/dlproject/DL_TEP_Sequence_Prediction_Classification.ipynb ]; then
  cp /mnt/c/work/dlproject/DL_TEP_Sequence_Prediction_Classification.ipynb "${PROJECT_DIR}/DL_TEP_Sequence_Prediction_Classification.ipynb" || true
fi

echo
echo "== TensorFlow build info =="
python - <<'PY'
import tensorflow as tf
print("TensorFlow:", tf.__version__)
print(tf.sysconfig.get_build_info())
PY

echo
echo "== GPU check =="
python "${PROJECT_DIR}/check_tf_gpu.py"

echo
echo "Done. In VS Code/Jupyter, select kernel: dlproject TF Nightly GPU (WSL)"

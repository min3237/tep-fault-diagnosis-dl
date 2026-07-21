#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="${HOME}/work/dlproject"
VENV_DIR="${PROJECT_DIR}/.venv"

echo "== System =="
whoami
pwd
uname -a

echo
echo "== NVIDIA-SMI =="
nvidia-smi || true

echo
echo "== Project =="
cd "${PROJECT_DIR}"
echo "PROJECT_DIR=${PROJECT_DIR}"

if [ ! -d "${VENV_DIR}" ]; then
  echo "Creating venv at ${VENV_DIR}"
  python3 -m venv "${VENV_DIR}"
fi

source "${VENV_DIR}/bin/activate"

echo
echo "== Python before fix =="
python --version
python -m pip --version || true

echo
echo "== Upgrade packaging tools =="
python -m ensurepip --upgrade || true
python -m pip install --upgrade pip setuptools wheel

echo
echo "== Reinstall TensorFlow CUDA package set =="
python -m pip uninstall -y tensorflow tensorflow-cpu tf-nightly keras keras-nightly || true
python -m pip install --upgrade "tensorflow[and-cuda]"
python -m pip install --upgrade keras-tuner scikit-learn pandas numpy matplotlib seaborn joblib jupyter ipykernel

echo
echo "== Install Jupyter kernel =="
python -m ipykernel install --user --name dlproject-tf-gpu --display-name "dlproject TF GPU (WSL)"

echo
echo "== Installed GPU-related packages =="
python -m pip list | grep -E "tensorflow|keras|nvidia|cuda|cudnn|triton" || true

echo
echo "== TensorFlow build info =="
python - <<'PY'
import tensorflow as tf
print(tf.__version__)
print(tf.sysconfig.get_build_info())
PY

echo
echo "== Create TensorFlow CUDA library symlinks =="
python - <<'PY'
import pathlib
import tensorflow as tf

tf_dir = pathlib.Path(tf.__file__).resolve().parent
site_dir = tf_dir.parent
nvidia_dir = site_dir / "nvidia"

print("tensorflow dir:", tf_dir)
print("nvidia dir:", nvidia_dir)

if not nvidia_dir.exists():
    raise SystemExit("No pip-installed nvidia package directory found. tensorflow[and-cuda] may not be installed correctly.")

linked = 0
for lib in nvidia_dir.glob("*/lib/*.so*"):
    target = tf_dir / lib.name
    if target.exists() or target.is_symlink():
        target.unlink()
    target.symlink_to(lib)
    linked += 1

print("linked shared libraries:", linked)
PY

echo
echo "== Link ptxas into venv =="
python - <<'PY'
import pathlib
import sys

try:
    import nvidia.cuda_nvcc
except Exception as exc:
    print("nvidia.cuda_nvcc is not importable:", exc)
    raise SystemExit(0)

if nvidia.cuda_nvcc.__file__ is None:
    print("nvidia.cuda_nvcc has no __file__; skipping ptxas link")
    raise SystemExit(0)

root = pathlib.Path(nvidia.cuda_nvcc.__file__).resolve().parents[1]
matches = list(root.glob("*/bin/ptxas")) + list(root.glob("bin/ptxas"))
if not matches:
    print("ptxas not found under", root)
    raise SystemExit(0)

venv_bin = pathlib.Path(sys.executable).resolve().parent
target = venv_bin / "ptxas"
if target.exists() or target.is_symlink():
    target.unlink()
target.symlink_to(matches[0])
print("linked ptxas:", target, "->", matches[0])
PY

echo
echo "== Copy latest helper files from Windows project if available =="
if [ -f /mnt/c/work/dlproject/check_tf_gpu.py ]; then
  cp /mnt/c/work/dlproject/check_tf_gpu.py "${PROJECT_DIR}/check_tf_gpu.py"
fi
if [ -f /mnt/c/work/dlproject/DL_TEP_Sequence_Prediction_Classification.ipynb ]; then
  cp /mnt/c/work/dlproject/DL_TEP_Sequence_Prediction_Classification.ipynb "${PROJECT_DIR}/DL_TEP_Sequence_Prediction_Classification.ipynb"
fi

echo
echo "== GPU check =="
python "${PROJECT_DIR}/check_tf_gpu.py"

echo
echo "Done. If GPUs is still [], paste the full output above."

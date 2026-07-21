# WSL2 Ubuntu TensorFlow GPU setup

Ubuntu terminal에서 아래 명령을 순서대로 실행한다.

## 1. GPU 연결 확인

```bash
nvidia-smi
```

RTX 5070 Ti가 보이면 WSL에서 GPU를 볼 수 있는 상태다.

## 2. Python 가상환경 생성

```bash
sudo apt update
sudo apt install -y python3 python3-venv python3-pip

cd ~
python3 -m venv tf
source ~/tf/bin/activate
python -m pip install --upgrade pip setuptools wheel
```

## 3. TensorFlow GPU 설치

```bash
python -m pip install "tensorflow[and-cuda]"
python -m pip install keras-tuner scikit-learn pandas numpy matplotlib seaborn joblib jupyter ipykernel
python -m ipykernel install --user --name dlproject-tf-gpu --display-name "dlproject TF GPU (WSL)"
```

## 4. TensorFlow GPU 인식 확인

```bash
python - <<'PY'
import sys
import tensorflow as tf

print("Python:", sys.executable)
print("TensorFlow:", tf.__version__)
print("GPUs:", tf.config.list_physical_devices("GPU"))
PY
```

`GPUs: [PhysicalDevice(...)]` 형태로 나오면 성공이다.

## GPU 라이브러리 오류가 날 때

`Cannot dlopen some GPU libraries` 또는 `GPUs: []`가 나오면 아래를 실행한다.

```bash
source ~/tf/bin/activate
python -m pip install --upgrade "tensorflow[and-cuda]"

export LD_LIBRARY_PATH="$(python - <<'PY'
import pathlib
import site

paths = []
for base in site.getsitepackages():
    nvidia_dir = pathlib.Path(base) / "nvidia"
    if nvidia_dir.exists():
        paths.extend(str(p) for p in nvidia_dir.glob("*/lib") if p.is_dir())
print(":".join(paths))
PY
):$LD_LIBRARY_PATH"

python - <<'PY'
import sys
import tensorflow as tf

print("Python:", sys.executable)
print("TensorFlow:", tf.__version__)
print("GPUs:", tf.config.list_physical_devices("GPU"))
PY
```

위 명령으로 GPU가 잡히면, 매번 자동 적용되도록 `~/tf/bin/activate` 마지막에 `LD_LIBRARY_PATH` 설정을 추가한다.

## RTX 50 계열에서 TensorFlow 2.21 GPU가 계속 안 잡힐 때

`tf.sysconfig.get_build_info()`의 `cuda_compute_capabilities`가 `sm_89`, `compute_90`까지만 나오고 RTX 5070 Ti에서 계속 `GPUs: []`이면 stable TensorFlow 빌드가 GPU 아키텍처를 아직 제대로 지원하지 못하는 상황일 수 있다.

이때는 WSL Ubuntu에서 nightly 빌드로 전환한다.

```bash
cp /mnt/c/work/dlproject/switch_wsl_tf_nightly.sh ~/switch_wsl_tf_nightly.sh
chmod +x ~/switch_wsl_tf_nightly.sh
~/switch_wsl_tf_nightly.sh
```

성공 후 VS Code/Jupyter에서 `dlproject TF Nightly GPU (WSL)` 커널을 선택한다.

## 5. 프로젝트와 데이터 복사

WSL 내부 파일시스템이 `/mnt/c`보다 빠르므로 최종 학습은 복사해서 실행하는 것을 권장한다.

```bash
cp -r /mnt/c/work/dlproject ~/dlproject
cp -r /mnt/c/work/dataset ~/dataset
cd ~/dlproject
source ~/tf/bin/activate
jupyter notebook --ip 0.0.0.0 --no-browser
```

출력되는 `http://127.0.0.1:8888/...` 주소를 Windows 브라우저에서 열고,
`DL_TEP_Sequence_Prediction_Classification.ipynb`의 하단 `최종 로직` 섹션을 실행한다.

## VS Code/Jupyter 커널 선택 주의

WSL/Linux 가상환경의 Python 경로는 `Scripts/python.exe`가 아니라 `bin/python`이어야 한다.

잘못된 예:

```text
\\wsl.localhost\Ubuntu-24.04\home\min\work\.venv\Scripts\python.exe
```

올바른 예:

```text
/home/min/work/dlproject/.venv/bin/python
```

VS Code에서 커널을 고를 때는 `dlproject TF GPU (WSL)` 또는 `.venv/bin/python`을 선택한다.

# Windows GPU PyTorch 실행 방법

TensorFlow는 Windows native NVIDIA GPU 지원이 제한적이므로, Windows에서 RTX 5070 Ti를 쓰려면 PyTorch CUDA 경로를 사용한다.

## 1. Windows venv 활성화

PowerShell에서 실행한다.

```powershell
cd C:\work\dlproject
C:\work\.venv\Scripts\Activate.ps1
```

## 2. PyTorch CUDA 설치

RTX 50 계열은 최신 CUDA 빌드가 필요할 수 있으므로 먼저 CUDA 12.8 빌드를 시도한다.

```powershell
python -m pip install --upgrade pip setuptools wheel
python -m pip install --index-url https://download.pytorch.org/whl/cu128 torch torchvision torchaudio
python -m pip install pandas numpy scikit-learn joblib matplotlib seaborn
```

설치 후 GPU 확인:

```powershell
python - <<'PY'
import torch
print("torch:", torch.__version__)
print("cuda available:", torch.cuda.is_available())
print("device:", torch.cuda.get_device_name(0) if torch.cuda.is_available() else None)
PY
```

성공 기준:

```text
cuda available: True
device: NVIDIA GeForce RTX 5070 Ti
```

## 3. 최종 학습 실행

```powershell
python DL_TEP_PyTorch_Final_Windows_GPU.py
```

이미 `model/best_next_forecaster.pt`가 있고 classifier만 다시 학습하려면:

```powershell
python DL_TEP_PyTorch_Retrain_Classifier_Windows_GPU.py
```

## 4. 저장 산출물

```text
model/best_next_forecaster.pt
model/best_fault_classifier.pt
model/tep_feature_scaler.pkl
model/fault_label_encoder.pkl
model/dl_model_metadata_pytorch.json
```

## 5. GPU 사용률 확인

다른 PowerShell 창에서:

```powershell
nvidia-smi -l 1
```

학습 중 `python.exe`가 Processes에 보이고 `GPU-Util`이 올라가면 정상이다.

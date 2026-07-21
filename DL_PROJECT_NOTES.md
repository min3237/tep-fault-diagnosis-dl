# TEP DL 프로젝트 정리

## 프로젝트 목적

기존 ML 프로젝트와 동일한 Tennessee Eastman Process 데이터셋을 사용해 딥러닝 기반 이상 예측/분류 프로젝트를 구성한다.

목표는 2단계이다.

1. 최근 10개 시점의 전체 센서/조작변수 값을 입력으로 받아 다음 시점의 전체 feature를 예측한다.
2. 최근 9개 실제 feature row와 예측된 다음 feature row를 결합해 정상 여부와 fault case별 확률을 계산한다.

## 모델 구조

```text
[t-10 ~ t-1] 전체 feature sequence
        -> GRU/LSTM Forecaster
        -> t 시점 전체 feature 예측

[t-9 ~ t-1 실제 feature, t 예측 feature]
        -> Dense Classifier
        -> faultNumber별 softmax 확률
```

## 주요 파일

| 경로 | 설명 |
|---|---|
| `DL_TEP_Sequence_Prediction_Classification.ipynb` | DL 학습/튜닝/평가 전체 노트북 |
| `DL_TEP_PyTorch_Final_Windows_GPU.py` | Windows GPU용 PyTorch 최종 학습 스크립트 |
| `DL_TEP_PyTorch_Retrain_Classifier_Windows_GPU.py` | 저장된 forecaster를 재사용해 classifier만 재학습하는 스크립트 |
| `streamlit_app.py` | 저장된 PyTorch 모델을 사용한 Streamlit 추론 앱 |
| `model/best_next_forecaster.keras` | 다음 시점 전체 센서값 예측 모델 체크포인트 |
| `model/best_fault_classifier.keras` | fault case 분류 모델 체크포인트 |
| `model/best_next_forecaster.pt` | PyTorch 다음 시점 feature 예측 모델 |
| `model/best_fault_classifier.pt` | PyTorch fault case 분류 모델 |
| `model/tep_feature_scaler.pkl` | feature scaling 정보 |
| `model/fault_label_encoder.pkl` | faultNumber label encoding 정보 |
| `model/dl_model_metadata.json` | 서비스 연동용 메타정보 |
| `model/dl_model_metadata_pytorch.json` | PyTorch/Streamlit 연동용 메타정보 |
| `report/` | 추후 그래프/결과표 저장 위치 |

## 데이터 경로

데이터는 기존 프로젝트와 같이 쓰기 위해 다음 경로를 기준으로 한다.

```text
C:\work\dataset\TEP_Faulty_Training.csv
C:\work\dataset\TEP_Faulty_Testing.csv
```

노트북 내부에서는 현재 위치를 프로젝트 루트로 보고 `PROJECT_DIR.parent / "dataset"` 방식으로 잡는다.

## 학습 전략

- 현재 노트북 기본 설정은 전체 train/test 데이터의 앞쪽 30%만 사용한다.
- 예측 모델은 정상 패턴 학습이 목적이므로 우선 `faultNumber == 0` 구간을 정상 데이터로 간주한다.
- 현재 사용한 데이터 구간에 `faultNumber == 0` row가 없으면 `sample <= 160` 시작 정상 구간을 fallback으로 사용한다.
- 예측 모델은 최근 10개 시점의 전체 feature sequence를 보고 다음 시점 feature를 예측한다.
- 예측 모델 loss는 큰 오차에 덜 민감한 `Huber(delta=1.0)`을 사용한다.
- 빠른 테스트를 위해 GPU가 있으면 mixed precision과 XLA JIT를 시도하고, batch size를 크게 잡는다.
- 분류 모델은 예측 모델의 출력값을 실제 서비스 상황처럼 사용한다.
- `sample <= 160` 구간은 fault run이어도 정상 구간으로 보고 class 0으로 처리한다.
- 딥러닝 입력은 `StandardScaler`로 스케일링한다.

## 사용 기능

- `KerasTuner Hyperband`: GRU/LSTM, unit 수, layer 수, dropout, learning rate 자동 탐색
- `ModelCheckpoint`: 가장 좋은 모델 저장
- `EarlyStopping`: 성능 개선이 멈추면 학습 중단
- `ReduceLROnPlateau`: validation 성능 정체 시 learning rate 감소
- `class_weight`: fault class 불균형 완화

## 실행 순서

1. `DL_TEP_Sequence_Prediction_Classification.ipynb` 실행
2. 필요 시 첫 셀의 `%pip install` 주석 해제 후 라이브러리 설치
3. 데이터 로드 확인
4. Forecaster 튜닝 및 학습
5. Classifier 튜닝 및 학습
6. Test 데이터 평가
7. 저장된 모델과 metadata를 Streamlit/API에서 사용

## 최종 학습 로직

노트북 하단의 `최종 로직` 섹션은 위의 튜닝/실험 코드를 그대로 남긴 상태에서 전체 train/test 데이터를 사용한다.
이 섹션은 튜닝에서 찾은 최적 하이퍼파라미터를 고정해 데이터 로드, scaler 학습, forecaster 학습/저장, classifier 학습/저장, validation/test 평가, metadata 저장까지 한 번에 수행한다.

## Windows GPU 실행 경로

Windows native TensorFlow는 최신 NVIDIA GPU 지원이 제한적이므로, Windows에서 GPU를 사용하려면 `DL_TEP_PyTorch_Final_Windows_GPU.py`를 실행한다.
설치와 실행 명령은 `WINDOWS_GPU_PYTORCH_COMMANDS.md`에 정리했다.
classifier만 다시 학습할 때는 저장된 forecaster를 재사용하는 `DL_TEP_PyTorch_Retrain_Classifier_Windows_GPU.py`를 실행한다.

## 최종 PyTorch 모델 결과

최종 채택 구조는 PyTorch 기반 Windows GPU 학습 결과이다.

```text
Forecaster 입력: t-10 ~ t-1 실제 feature sequence
Forecaster 출력: t 시점 전체 feature 예측

Classifier 입력: t-9 ~ t-1 실제 feature 9개 row + t 예측 feature 1개 row
Classifier 출력: faultNumber별 확률
```

전체 test 데이터 기준 최종 성능은 다음과 같다.

| 지표 | 값 |
|---|---:|
| Accuracy | 0.78 |
| Macro Precision | 0.89 |
| Macro Recall | 0.85 |
| Macro F1 | 0.86 |

이전 `t-1 실제 feature + t 예측 feature` 구조보다 `t-9 ~ t-1 실제 feature + t 예측 feature` 구조가 더 좋은 성능을 보였다.

## Streamlit 실행

저장된 PyTorch 모델을 사용해 추론 앱을 실행한다.

```powershell
cd C:\work\dlproject
C:\work\.venv\Scripts\Activate.ps1
streamlit run streamlit_app.py
```

앱은 CSV 파일을 업로드하거나 기본 테스트 데이터 `C:\work\dataset\TEP_Faulty_Testing.csv`를 사용한다.
현재 앱은 업로드 UI 없이 기본 테스트 데이터 `C:\work\dataset\TEP_Faulty_Testing.csv`를 사용한다.
선택한 10개 row window로 다음 feature를 예측하고, faultNumber별 확률을 출력한다.
`Performance` 탭에서는 최종 test 성능과 class별 precision/recall/F1을 확인할 수 있다.

## 기존 ML 프로젝트와 차이

기존 RandomForest 방식은 각 센서를 따로 예측하고 예측 오차 threshold로 이상 여부를 판단했다.
DL 방식은 전체 센서 상태를 한 번에 예측하고, 그 예측 결과를 분류 모델에 넣어 오류 확률과 fault case 확률까지 직접 계산한다.

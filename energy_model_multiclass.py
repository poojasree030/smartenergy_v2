import pandas as pd
import numpy as np
from sklearn.neural_network import MLPClassifier
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import (accuracy_score, confusion_matrix,
                             classification_report)
import warnings
warnings.filterwarnings('ignore')

# ── 1. LOAD DATA ──────────────────────────────────────────────────────────────
df = pd.read_csv('household_power_consumption.txt', sep=';',
                 na_values='?', low_memory=False)

features = ['Global_active_power', 'Voltage', 'Global_intensity']
df = df[features].dropna()
for col in features:
    df[col] = pd.to_numeric(df[col], errors='coerce')
df = df.dropna()

# ── 2. CHECK ACTUAL DATA RANGES ───────────────────────────────────────────────
print("── Actual Dataset Ranges ─────────────────────────────────")
print(f"Power   : min={df['Global_active_power'].min():.2f}, max={df['Global_active_power'].max():.2f}, mean={df['Global_active_power'].mean():.2f}")
print(f"Voltage : min={df['Voltage'].min():.2f}, max={df['Voltage'].max():.2f}, mean={df['Voltage'].mean():.2f}")
print(f"Current : min={df['Global_intensity'].min():.2f}, max={df['Global_intensity'].max():.2f}, mean={df['Global_intensity'].mean():.2f}")

P = df['Global_active_power']
V = df['Voltage']
I = df['Global_intensity']

# ── 3. MULTI-CLASS FAULT LABELING ────────────────────────────────────────────
# Class 0: Normal          → typical household operation
# Class 1: Peak Load       → power > 3 kW
# Class 2: Voltage Drop    → voltage < 233V (lower quartile of dataset)
# Class 3: Phase Imbalance → voltage > 246V AND current > 8A
# Class 4: Overheating Risk→ current > 14A AND power < 4 kW

def label_fault(row):
    p = row['Global_active_power']
    v = row['Voltage']
    i = row['Global_intensity']
    if i > 14 and p < 4.0:
        return 4  # Overheating Risk
    elif v > 246 and i > 8:
        return 3  # Phase Imbalance
    elif v < 233:
        return 2  # Voltage Drop
    elif p > 3:
        return 1  # Peak Load
    else:
        return 0  # Normal

df['label'] = df.apply(label_fault, axis=1)

class_names = {0: 'Normal', 1: 'Peak Load', 2: 'Voltage Drop',
               3: 'Phase Imbalance', 4: 'Overheating Risk'}

print("\n── Fault Class Distribution ──────────────────────────────")
for c, name in class_names.items():
    count = (df['label'] == c).sum()
    print(f"  Class {c} ({name}): {count:,} ({count/len(df)*100:.1f}%)")

present_classes = sorted(df['label'].unique())
print(f"\nClasses found in dataset: {present_classes}")

X = df[features].values
y = df['label'].values

# ── 4. TRAIN/TEST SPLIT ───────────────────────────────────────────────────────
X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.2, random_state=42, stratify=y)

# ── 5. NORMALISE ──────────────────────────────────────────────────────────────
scaler = StandardScaler()
X_train_sc = scaler.fit_transform(X_train)
X_test_sc  = scaler.transform(X_test)

print("\n── Scaler Parameters ─────────────────────────────────────")
print(f"Mean : {scaler.mean_}")
print(f"Std  : {scaler.scale_}")

# ── 6. TRAIN MLP ──────────────────────────────────────────────────────────────
model = MLPClassifier(hidden_layer_sizes=(16, 8), activation='relu',
                      max_iter=500, random_state=42, learning_rate_init=0.001)
model.fit(X_train_sc, y_train)

# ── 7. EVALUATE ───────────────────────────────────────────────────────────────
y_pred = model.predict(X_test_sc)

print("\n── Software Performance ──────────────────────────────────")
print(f"Overall Accuracy : {accuracy_score(y_test, y_pred):.4f}")
print("\nClassification Report:")
print(classification_report(y_test, y_pred, labels=present_classes,
      target_names=[class_names[i] for i in present_classes]))
print("Confusion Matrix:")
print(confusion_matrix(y_test, y_pred, labels=present_classes))

# ── 8. WEIGHTS FOR VERILOG ────────────────────────────────────────────────────
print("\n── MLP Weights (for Verilog RTL) ─────────────────────────")
for i, (W, b) in enumerate(zip(model.coefs_, model.intercepts_)):
    print(f"Layer {i+1} shape: {W.shape}")
    print(f"Layer {i+1} W:\n{np.round(W, 4)}")
    print(f"Layer {i+1} b: {np.round(b, 4)}\n")

# ── 9. SAMPLE PREDICTIONS ────────────────────────────────────────────────────
print("── Sample Predictions ────────────────────────────────────")
samples = [[1.5,238,7],[4.0,242,17],[2.0,230,9],[2.5,248,12],[2.8,238,16]]
labels  = ['Normal','Peak Load','Voltage Drop','Phase Imbalance','Overheating Risk']
for s, exp in zip(samples, labels):
    pred = model.predict(scaler.transform([s]))[0]
    conf = model.predict_proba(scaler.transform([s]))[0][pred]
    print(f"  P={s[0]} V={s[1]} I={s[2]} → {class_names[pred]} "
          f"(Expected:{exp}) Conf:{conf*100:.1f}%")

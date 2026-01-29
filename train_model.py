import json
import numpy as np
import tensorflow as tf
import random
import string

# --- CONFIGURATION ---
MAX_VOCAB_SIZE = 512  # Input vector size
HIDDEN_UNITS = 128
EPOCHS = 20

# --- 1. DETERMINISTIC HASH FUNCTION (CRITICAL FOR MOBILE APP) ---
# This ensures "Paracetamol" gives the exact same numbers in Python and Flutter
def stable_hash(text):
    h = 0
    for char in text:
        h = (h * 31 + ord(char)) % 4294967296
    return h % MAX_VOCAB_SIZE

def text_to_vector(text):
    text = text.lower()
    vector = np.zeros(MAX_VOCAB_SIZE, dtype=np.float32)
    
    # Create Trigrams (e.g., "par" -> ["par", "ara", "rac"])
    if len(text) < 3:
        trigrams = [text]
    else:
        trigrams = [text[i:i+3] for i in range(len(text)-2)]
    
    for tri in trigrams:
        idx = stable_hash(tri)
        vector[idx] = 1.0
    return vector

# --- 2. LOAD DATA ---
try:
    with open('assets/med_voice_final_dataset.json', 'r', encoding='utf-8') as f:
        data = json.load(f)
except FileNotFoundError:
    print("ERROR: Could not find 'assets/med_voice_final_dataset.json'")
    print("Make sure you are running this from the 'aushadi_setu' folder.")
    exit()

medicine_names = [item['name'] for item in data]
num_classes = len(medicine_names)
print(f"Loaded {num_classes} medicines.")

# --- 3. DATA AUGMENTATION (TEACH AI TO READ TYPOS) ---
def simulate_ocr_error(text):
    if random.random() > 0.5: return text 
    chars = list(text)
    if not chars: return text
    error_type = random.choice(['del', 'swap', 'sub'])
    idx = random.randint(0, len(chars)-1)
    
    if error_type == 'del' and len(chars) > 3:
        del chars[idx]
    elif error_type == 'swap' and idx < len(chars)-1:
        chars[idx], chars[idx+1] = chars[idx+1], chars[idx]
    elif error_type == 'sub':
        chars[idx] = random.choice(string.ascii_lowercase)
    return "".join(chars)

# --- 4. PREPARE TRAINING DATA ---
X = []
y = []

print("Generating training data...")
for idx, name in enumerate(medicine_names):
    # Add original
    X.append(text_to_vector(name))
    y.append(idx)
    
    # Add 10 noisy versions (More robust)
    for _ in range(10):
        noisy = simulate_ocr_error(name)
        X.append(text_to_vector(noisy))
        y.append(idx)

X = np.array(X)
y = np.array(y)

# --- 5. TRAIN MODEL ---
model = tf.keras.Sequential([
    tf.keras.layers.Input(shape=(MAX_VOCAB_SIZE,)),
    tf.keras.layers.Dense(HIDDEN_UNITS, activation='relu'),
    tf.keras.layers.Dropout(0.3),
    tf.keras.layers.Dense(num_classes, activation='softmax')
])

model.compile(optimizer='adam', loss='sparse_categorical_crossentropy', metrics=['accuracy'])
print("Starting training...")
model.fit(X, y, epochs=EPOCHS, batch_size=32)

# --- 6. EXPORT TO TFLITE ---
converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite_model = converter.convert()

with open('assets/medicine_model.tflite', 'wb') as f:
    f.write(tflite_model)

print("\nSUCCESS! 'medicine_model.tflite' created in assets folder.")
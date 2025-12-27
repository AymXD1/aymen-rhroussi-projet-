
import pandas as pd
import numpy as np
import tensorflow as tf
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder
import pickle
import os

# Paths
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_PATH = os.path.join(BASE_DIR, '../data/dataset.csv')
MODEL_PATH = os.path.join(BASE_DIR, '../disease_model.h5')
PREPROCESSOR_PATH = os.path.join(BASE_DIR, '../preprocessors.pkl')

def train():
    print("Loading dataset...")
    try:
        df = pd.read_csv(DATA_PATH)
    except FileNotFoundError:
        print(f"Error: Dataset not found at {DATA_PATH}")
        return

    # Handle potential trailing commas causing empty columns (common in this dataset)
    df.dropna(axis=1, how='all', inplace=True)
    
    # Identify target column
    target_col = 'prognosis'
    if target_col not in df.columns:
        # Fallback: assume last column is target if named appropriately or just index
        target_col = df.columns[-1]
    
    print(f"Target column detected: {target_col}")

    X = df.drop(columns=[target_col])
    y = df[target_col]

    # Encoder for target
    encoder = LabelEncoder()
    y_encoded = encoder.fit_transform(y)
    
    # Save the encoder and feature names for inference
    preprocessors = {
        'encoder': encoder,
        'features': X.columns.tolist()
    }
    with open(PREPROCESSOR_PATH, 'wb') as f:
        pickle.dump(preprocessors, f)
    
    # Split data (though for this specific dataset, it's small, we might use all for final training, but let's split to validate)
    X_train, X_test, y_train, y_test = train_test_split(X, y_encoded, test_size=0.2, random_state=42)

    # Model Architecture
    model = tf.keras.models.Sequential([
        tf.keras.layers.Input(shape=(X_train.shape[1],)),
        tf.keras.layers.Dense(64, activation='relu'),
        tf.keras.layers.Dropout(0.2),
        tf.keras.layers.Dense(32, activation='relu'),
        tf.keras.layers.Dense(len(encoder.classes_), activation='softmax')
    ])

    model.compile(optimizer='adam',
                  loss='sparse_categorical_crossentropy',
                  metrics=['accuracy'])

    # Train
    print("Training model...")
    model.fit(X_train, y_train, epochs=50, batch_size=32, validation_data=(X_test, y_test))

    # Evaluate
    loss, accuracy = model.evaluate(X_test, y_test)
    print(f"Test Accuracy: {accuracy * 100:.2f}%")

    # Save
    model.save(MODEL_PATH)
    print(f"Model saved to {MODEL_PATH}")

if __name__ == "__main__":
    train()

import tensorflow as tf
import numpy as np
import pickle
import os

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_PATH = os.path.join(BASE_DIR, 'disease_model.h5')
PREPROCESSOR_PATH = os.path.join(BASE_DIR, 'preprocessors.pkl')

_model = None
_encoder = None
_features = None

def load_model():
    global _model, _encoder, _features
    try:
        if os.path.exists(MODEL_PATH):
            _model = tf.keras.models.load_model(MODEL_PATH)
            print(f"Model loaded from {MODEL_PATH}")
        else:
            print("Model file not found. Inference will fail.")

        if os.path.exists(PREPROCESSOR_PATH):
            with open(PREPROCESSOR_PATH, 'rb') as f:
                data = pickle.load(f)
                _encoder = data['encoder']
                _features = data['features']
            print("Preprocessors loaded")
        else:
            print("Preprocessor file not found.")
            
    except Exception as e:
        print(f"Error loading model: {e}")

def predict_disease(symptoms: list):
    """
    Predicts disease given a list of symptoms (strings).
    """
    if _model is None or _features is None:
        return "Model not loaded", 0.0

    # Create input vector
    input_vector = np.zeros(len(_features))
    
    # Map input symptoms to features
    # Dataset features uses underscores, e.g. "skin_rash"
    # We try to match loosely (strip spaces, lower)
    
    feature_map = {f.replace('_', ' ').strip().lower(): i for i, f in enumerate(_features)}
    
    matched_symptoms = []
    for s in symptoms:
        clean_s = s.strip().lower()
        if clean_s in feature_map:
            idx = feature_map[clean_s]
            input_vector[idx] = 1
            matched_symptoms.append(s)
        # Try with underscores?
        clean_s_under = clean_s.replace(' ', '_')
        if clean_s_under in feature_map: # actually feature_map keys have spaces per my logic above? 
            # Wait, dataset columns are like 'skin_rash'.
            # My feature_map key above transforms 'skin_rash' -> 'skin rash'.
            # So 'skin rash' input should match.
            pass
            
    if not matched_symptoms:
        return "No known symptoms detected", 0.0

    input_vector = input_vector.reshape(1, -1)
    
    # Predict
    prediction = _model.predict(input_vector)
    confidence = np.max(prediction)
    class_idx = np.argmax(prediction)
    
    disease = _encoder.inverse_transform([class_idx])[0]
    
    return disease, float(confidence)

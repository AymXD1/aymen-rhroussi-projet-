import React, { useState } from 'react';

const AIRecommender = () => {
    const [symptoms, setSymptoms] = useState('');
    const [result, setResult] = useState(null);
    const [loading, setLoading] = useState(false);
    const [error, setError] = useState('');

    const handlePredict = async () => {
        if (!symptoms.trim()) return;

        setLoading(true);
        setError('');
        setResult(null);

        try {
            // Split by comma and clean up
            const symptomsList = symptoms.split(',').map(s => s.trim()).filter(s => s);

            const response = await fetch('http://localhost:8000/predict', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                },
                body: JSON.stringify({ symptoms: symptomsList }),
            });

            if (!response.ok) {
                throw new Error('AI Service unavailable or error in prediction');
            }

            const data = await response.json();
            setResult(data);
        } catch (err) {
            console.error(err);
            setError('Failed to get prediction. Ensure AI service is running.');
        } finally {
            setLoading(false);
        }
    };

    return (
        <section className="ai-recommender">
            <h2>🤖 AI Assistant Diagnostic</h2>
            <p style={{ color: '#94a3b8', marginBottom: '1.5rem' }}>
                Décrivez vos symptômes (séparés par des virgules) pour obtenir une prédiction préliminaire.
            </p>

            <div className="input-group">
                <label>Symptômes</label>
                <input
                    type="text"
                    placeholder="ex: fever, headache, nausea"
                    value={symptoms}
                    onChange={(e) => setSymptoms(e.target.value)}
                    onKeyDown={(e) => e.key === 'Enter' && handlePredict()}
                />
            </div>

            <button
                onClick={handlePredict}
                disabled={loading || !symptoms}
                style={{ width: '100%', marginBottom: '1.5rem' }}
            >
                {loading ? 'Analyse en cours...' : '🧠 Analyser les Symptômes'}
            </button>

            {error && (
                <div style={{ padding: '1rem', background: 'rgba(239, 68, 68, 0.2)', borderRadius: '1rem', color: '#fca5a5', border: '1px solid #ef4444' }}>
                    {error}
                </div>
            )}

            {result && (
                <div className="result-card">
                    <div className="result-header">
                        <span className="disease-name">{result.disease}</span>
                        <span className="confidence-badge">
                            {(result.confidence * 100).toFixed(1)}% Confiance
                        </span>
                    </div>

                    <div style={{ marginTop: '1rem', padding: '1rem', background: 'rgba(0,0,0,0.2)', borderRadius: '0.5rem' }}>
                        <strong style={{ color: '#60a5fa' }}>Recommandation:</strong>
                        <p style={{ margin: '0.5rem 0 0 0', fontSize: '0.95rem' }}>
                            {result.recommended_treatment}
                        </p>
                    </div>

                    <div style={{ marginTop: '1rem', fontSize: '0.8rem', color: '#94a3b8', fontStyle: 'italic' }}>
                        *Ceci est une estimation IA et ne remplace pas un avis médical professionnel.
                    </div>
                </div>
            )}
        </section>
    );
};

export default AIRecommender;

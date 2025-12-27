# Startup Script for Health Decentralized App (NO DEPLOY)

$root = $PSScriptRoot

# 1. Start Blockchain (Hardhat Node) - DISABLED because User uses Ganache
# Write-Host "Starting Blockchain Node..." -ForegroundColor Green
# Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\backend'; npx hardhat node"

# Wait a bit
# Start-Sleep -Seconds 2

# 2. Deploy Smart Contract to GANACHE -> SKIPPED
Write-Host "SKIPPING Smart Contract Deployment (Data Persisted)" -ForegroundColor Green

# 3. Start AI Service
Write-Host "Starting AI Service..." -ForegroundColor Magenta
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\ai_service'; uvicorn main:app --host 0.0.0.0 --port 8000 --reload"

# 4. Start Web Frontend
Write-Host "Starting Web Frontend..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\frontend'; npm start"

# 5. Start Mobile App
# Note: Flutter needs a connected device. This will launch it.
Write-Host "Starting Mobile App..." -ForegroundColor Blue
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\mobile'; flutter run"

Write-Host "All services launching (using EXISTING blockchain data)." -ForegroundColor Yellow

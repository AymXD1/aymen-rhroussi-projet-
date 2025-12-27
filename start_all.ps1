# Startup Script for Health Decentralized App

$root = $PSScriptRoot

# 1. Start Blockchain (Hardhat Node) - DISABLED because User uses Ganache
# Write-Host "Starting Blockchain Node..." -ForegroundColor Green
# Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\backend'; npx hardhat node"

# Wait a bit
# Start-Sleep -Seconds 2

# 2. Deploy Smart Contract to GANACHE
Write-Host "Deploying Smart Contracts to Ganache..." -ForegroundColor Green
Push-Location "$root\backend"
# Assumes Ganache is running on 7545 (defined in hardhat.config.cjs)
npx hardhat run scripts/deploy.js --network ganache
Pop-Location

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

Write-Host "All services launching in separate windows." -ForegroundColor Yellow

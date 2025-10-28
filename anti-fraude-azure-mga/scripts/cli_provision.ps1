
<# PowerShell – Provisionamento Azure (Windows) #>
[CmdletBinding()]
param(
  [string]$ResourceGroup = "rg-anti-fraude-rj",
  [string]$Location = "brazilsouth",
  [string]$StorageName = ("stfraude{0}" -f (Get-Random -Maximum 9999).ToString("0000")),
  [string]$KeyVaultName = ("kv-fraude-{0}" -f (Get-Random -Maximum 9999).ToString("0000")),
  [string]$FunctionAppName = ("func-antifraude-{0}" -f (Get-Random -Maximum 9999).ToString("0000")),
  [string]$DocIntelName = ("ai-docintel-{0}" -f (Get-Random -Maximum 9999).ToString("0000"))
)
$ErrorActionPreference = "Stop"
az account show > $null 2>&1; if ($LASTEXITCODE -ne 0) { az login | Out-Null }

az group create -n $ResourceGroup -l $Location | Out-Null
az storage account create -n $StorageName -g $ResourceGroup -l $Location --sku Standard_LRS | Out-Null
az storage container create --name entrada     --account-name $StorageName | Out-Null
az storage container create --name analise     --account-name $StorageName | Out-Null
az storage container create --name suspeitos   --account-name $StorageName | Out-Null
az storage container create --name evidencias  --account-name $StorageName | Out-Null

az cognitiveservices account create `
  -n $DocIntelName -g $ResourceGroup -l eastus `
  --kind FormRecognizer --sku S0 --yes | Out-Null

az keyvault create -n $KeyVaultName -g $ResourceGroup -l $Location | Out-Null
$endpoint = az cognitiveservices account show -n $DocIntelName -g $ResourceGroup --query properties.endpoint -o tsv
$key = az cognitiveservices account keys list -n $DocIntelName -g $ResourceGroup --query key1 -o tsv
az keyvault secret set --vault-name $KeyVaultName --name DOCINTEL-ENDPOINT --value $endpoint | Out-Null
az keyvault secret set --vault-name $KeyVaultName --name DOCINTEL-KEY --value $key | Out-Null

az functionapp create `
  --resource-group $ResourceGroup --consumption-plan-location $Location `
  --runtime python --runtime-version 3.10 `
  --functions-version 4 --name $FunctionAppName `
  --storage-account $StorageName | Out-Null

$identity = az functionapp identity assign -g $ResourceGroup -n $FunctionAppName | ConvertFrom-Json
$principalId = $identity.principalId
$kvId = az keyvault show -n $KeyVaultName -g $ResourceGroup --query id -o tsv
az role assignment create `
  --assignee-object-id $principalId `
  --assignee-principal-type ServicePrincipal `
  --role "Key Vault Secrets User" `
  --scope $kvId | Out-Null

$endpointId = az keyvault secret show --vault-name $KeyVaultName --name DOCINTEL-ENDPOINT --query id -o tsv
$keyId = az keyvault secret show --vault-name $KeyVaultName --name DOCINTEL-KEY --query id -o tsv
az functionapp config appsettings set -g $ResourceGroup -n $FunctionAppName --settings `
  "DOCINTEL_ENDPOINT=@Microsoft.KeyVault(SecretUri=$endpointId)" `
  "DOCINTEL_KEY=@Microsoft.KeyVault(SecretUri=$keyId)" `
  "STORAGE_ACCOUNT=$StorageName" `
  "CONTAINER_IN=entrada" `
  "CONTAINER_OK=analise" `
  "CONTAINER_BAD=suspeitos" `
  "CONTAINER_EVID=evidencias" | Out-Null

Write-Host "Provisionamento concluído."
Write-Host "Function App: $FunctionAppName"
Write-Host "Storage: $StorageName"
Write-Host "Key Vault: $KeyVaultName"
Write-Host "DocIntel: $DocIntelName (eastus)"


#!/usr/bin/env bash
set -euo pipefail

# ===== Ajuste estas variáveis =====
RG="rg-anti-fraude-rj"
LOC="brazilsouth"      # ou eastus
ST="stfraude$RANDOM"
KV="kv-fraude-$RANDOM"
APP="func-antifraude-$RANDOM"
AIS="ai-docintel-$RANDOM"
# ==================================

echo "[1/9] Criando Resource Group: $RG ($LOC)"
az group create -n "$RG" -l "$LOC"

echo "[2/9] Criando Storage: $ST"
az storage account create -n "$ST" -g "$RG" -l "$LOC" --sku Standard_LRS
az storage container create --name entrada     --account-name "$ST"
az storage container create --name analise     --account-name "$ST"
az storage container create --name suspeitos   --account-name "$ST"
az storage container create --name evidencias  --account-name "$ST"

echo "[3/9] Criando Azure AI Document Intelligence (eastus)"
az cognitiveservices account create   -n "$AIS" -g "$RG" -l eastus   --kind FormRecognizer --sku S0 --yes

echo "[4/9] Criando Key Vault: $KV"
az keyvault create -n "$KV" -g "$RG" -l "$LOC"
ENDP=$(az cognitiveservices account show -n "$AIS" -g "$RG" --query properties.endpoint -o tsv)
KEY=$(az cognitiveservices account keys list -n "$AIS" -g "$RG" --query key1 -o tsv)
az keyvault secret set --vault-name "$KV" --name DOCINTEL-ENDPOINT --value "$ENDP"
az keyvault secret set --vault-name "$KV" --name DOCINTEL-KEY --value "$KEY"

echo "[5/9] Criando Function App (Python 3.10)"
az functionapp create   --resource-group "$RG" --consumption-plan-location "$LOC"   --runtime python --runtime-version 3.10   --functions-version 4 --name "$APP"   --storage-account "$ST"

echo "[6/9] Ativando identidade gerenciada"
az functionapp identity assign -g "$RG" -n "$APP"
PRINCIPAL_ID=$(az functionapp identity show -g "$RG" -n "$APP" --query principalId -o tsv)

echo "[7/9] Concedendo acesso a segredos do Key Vault"
KV_ID=$(az keyvault show -n "$KV" -g "$RG" --query id -o tsv)
az role assignment create   --assignee-object-id "$PRINCIPAL_ID"   --assignee-principal-type ServicePrincipal   --role "Key Vault Secrets User"   --scope "$KV_ID"

echo "[8/9] App Settings referenciando segredos do Key Vault"
DOCINTEL_ENDPOINT_ID=$(az keyvault secret show --vault-name "$KV" --name DOCINTEL-ENDPOINT --query id -o tsv)
DOCINTEL_KEY_ID=$(az keyvault secret show --vault-name "$KV" --name DOCINTEL-KEY --query id -o tsv)

az functionapp config appsettings set -g "$RG" -n "$APP" --settings   "DOCINTEL_ENDPOINT=@Microsoft.KeyVault(SecretUri=$DOCINTEL_ENDPOINT_ID)"   "DOCINTEL_KEY=@Microsoft.KeyVault(SecretUri=$DOCINTEL_KEY_ID)"   "STORAGE_ACCOUNT=$ST"   "CONTAINER_IN=entrada"   "CONTAINER_OK=analise"   "CONTAINER_BAD=suspeitos"   "CONTAINER_EVID=evidencias"

echo "[9/9] Pronto! Anote os nomes:"
echo " - Function App: $APP"
echo " - Storage:      $ST"
echo " - Key Vault:    $KV"
echo " - DocIntel:     $AIS (região: eastus)"

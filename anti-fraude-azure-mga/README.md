
# Anti-Fraude de Documentos com Azure AI (Pipeline Simples)

Pipeline mínimo para análise antifraude de documentos (PDF/JPG/PNG) usando **Azure AI Document Intelligence** (Form Recognizer) + **Azure Functions (Python)** + **Azure Storage**.

**Repositório oficial:** https://github.com/marcosgaia/anti-fraude-azure

> Build: 2025-10-28

## 🔧 Arquitetura (mínima)
Storage (Blobs) → Blob Trigger (Function) → Azure AI Document Intelligence → Regras simples → Roteamento por score → Evidências (JSON)

```
storage
├─ entrada/      # upload de documentos
├─ analise/      # pendentes/revisão
├─ suspeitos/    # reprovados
└─ evidencias/   # saídas JSON com score e motivos
```

## ⚙️ Provisionamento no Windows (PowerShell)
1) Abra **Windows PowerShell** e rode:
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
cd scripts
.\cli_provision.ps1
```
> O script cria RG, Storage (com containers), Azure AI Document Intelligence (eastus), Key Vault (com segredos), Function App (Python 3.10) e configura os App Settings.

## 🚀 Deploy da Function
```powershell
cd function
func azure functionapp publish <NOME_DA_FUNCTION_APP> --python
```

## 🧪 Teste fim-a-fim
1. Envie um PDF/JPG para o container `entrada/` no Storage.
2. A Function extrai texto (Document Intelligence), aplica verificações simples (CPF, datas) e grava JSON em `evidencias/`.
3. O arquivo é movido para `analise/` (zona cinza) ou `suspeitos/` (score baixo).

## 📦 Estrutura do projeto
```
anti-fraude-azure/
├─ README.md
├─ LICENSE
├─ .gitignore
├─ scripts/
│  └─ cli_provision.ps1
└─ function/
   ├─ host.json
   ├─ local.settings.example.json
   ├─ requirements.txt
   └─ AnalyzeBlob/
      ├─ __init__.py
      └─ function.json
```

## 🐙 Como subir para **github.com/marcosgaia/anti-fraude-azure**
```powershell
# 1) descompacte este pacote em Downloads
# 2) entre na pasta
cd $HOME\Downloads\anti-fraude-azure

# 3) inicialize e envie
git init
git add .
git commit -m "Anti-fraude Azure AI: pipeline inicial"
git branch -M main
git remote add origin https://github.com/marcosgaia/anti-fraude-azure.git
git push -u origin main
```

MIT © Você

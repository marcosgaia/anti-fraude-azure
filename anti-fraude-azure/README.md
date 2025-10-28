
# Anti-Fraude de Documentos com Azure AI (Pipeline Simples)

> Pipeline mínimo para análise antifraude de documentos (PDF/JPG/PNG) usando **Azure AI Document Intelligence** (ex‑Form Recognizer) + **Azure Functions (Python)** + **Azure Storage**.  
> Pronto para publicar no **GitHub** e fazer deploy no Azure.

## 🔧 Arquitetura
Storage (Blobs) → Blob Trigger (Function) → Azure AI Document Intelligence → Regras simples → Roteamento por score → Evidências (JSON)

```
storage
├─ entrada/      # upload de documentos
├─ analise/      # pendentes/revisão
├─ suspeitos/    # reprovados
└─ evidencias/   # saídas JSON com score e motivos
```

## ⚙️ Provisionamento rápido (Azure CLI)
> Ajuste nomes/locais no script e rode:

```bash
bash scripts/cli_provision.sh
```

O script cria: Resource Group, Storage, Document Intelligence (em *eastus*), Key Vault (com segredos), Function App (Python) e configura variáveis de ambiente.

## 🚀 Deploy da Function
1. Instale as dependências locais (opcional para teste):
   ```bash
   cd function
   pip install -r requirements.txt
   ```
2. Publique para o Azure (requer Azure Functions Core Tools):
   ```bash
   func azure functionapp publish <NOME_DA_FUNCTION_APP> --python
   ```

## 🧪 Teste fim‑a‑fim
1. Envie um PDF/JPG para o container `entrada/` no Storage.  
2. A Function dispara, extrai texto via Document Intelligence e aplica verificações simples (CPF, datas).  
3. O arquivo é roteado para `analise/` (zona cinza) ou `suspeitos/` (baixo score).  
4. As evidências são gravadas em `evidencias/<arquivo>.json` com o **score** e **motivos**.

## 🧠 Próximos passos (opcional)
- Adicionar verificadores: **CNPJ (DV)**, **linha digitável de boleto x código de barras**, **QR da CNH**, **MRZ** (passaporte).
- Dashboards no **Application Insights**/**Power BI**.
- Endurecer segurança: VNet + Private Endpoints + RBAC + rotacionar segredos no **Key Vault**.

## 📁 Estrutura do repositório
```
anti-fraude-azure/
├─ README.md
├─ LICENSE
├─ .gitignore
├─ scripts/
│  └─ cli_provision.sh
└─ function/
   ├─ host.json
   ├─ local.settings.example.json
   ├─ requirements.txt
   └─ AnalyzeBlob/
      ├─ __init__.py
      └─ function.json
```

## 🐙 Como subir no GitHub
```bash
cd anti-fraude-azure
git init
git add .
git commit -m "Anti-fraude Azure AI: pipeline inicial"
git branch -M main
git remote add origin https://github.com/<seu-usuario>/<seu-repo>.git
git push -u origin main
```

> Dica: renomeie o repositório para algo como `azure-anti-fraud-docs`.

---

MIT © Você

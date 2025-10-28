Azure AI Anti-Fraude de Documentos

Automação inteligente para verificação de autenticidade de documentos usando Azure AI Document Intelligence, Azure Functions (Python) e Azure Storage.

Desenvolvido e mantido por @marcosgaia

💡 Integra OCR + Regras de Validação + Roteamento Automático

⚙️ Arquitetura
Usuário envia documento → Azure Blob (entrada)
    ↓ dispara Azure Function
        ↓ Azure AI Document Intelligence (OCR)
            ↓ Regras de Validação (CPF, CNPJ, boleto, CNH)
                ↓ Gera evidências (JSON)
                    ↓ Move para: analise / suspeitos / evidencias


Containers criados automaticamente:

Container	Função
entrada	Recebe documentos para análise
analise	Documentos válidos ou neutros
suspeitos	Documentos com indícios de fraude
evidencias	Saída JSON com score e logs
🧩 Validações implementadas
Tipo	Verificação	Lógica
CPF	Dígitos verificadores	+10 se válido, -20 se inválido
CNPJ	Dígitos verificadores	+10 se válido, -15 se inválido
Boleto Bancário	Linha digitável (47 dígitos), mod10 e mod11	+15 se válido, -15 se inválido
CNH (heurística)	CPF válido + CNH numérica + nome em caps	+10 se consistente
Datas	Dentro de intervalo plausível (1900–hoje)	penaliza datas inválidas

📎 Concessionárias (48 dígitos) ainda não são suportadas, mas são detectadas.

🧱 Estrutura do Projeto
anti-fraude-azure/
├─ README.md
├─ LICENSE
├─ .gitignore
├─ scripts/
│  └─ cli_provision.ps1       ← provisionamento automático Azure
└─ function/
   ├─ host.json
   ├─ requirements.txt
   ├─ local.settings.example.json
   └─ AnalyzeBlob/
      ├─ __init__.py          ← lógica principal (validações)
      └─ function.json        ← trigger Blob

⚡ Provisionamento (PowerShell no Windows)
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
cd scripts
.\cli_provision.ps1


Esse script:

Cria Resource Group e Storage com containers

Provisiona Azure AI Document Intelligence (Form Recognizer)

Gera Key Vault com segredos

Cria Function App Python 3.10

Configura App Settings automáticos

🚀 Deploy da Function
cd function
func azure functionapp publish <NOME_DA_FUNCTION_APP> --python


Requer Azure Functions Core Tools e Python 3.10+

🧪 Teste Fim-a-Fim

Envie um PDF ou imagem (JPG/PNG) para o container entrada/

Aguarde 20–30 segundos

Verifique:

JSON gerado em evidencias/

Documento roteado para analise/ ou suspeitos/

Logs no portal Azure → Function App → Monitor

🧰 Tecnologias

🧩 Azure AI Document Intelligence (Form Recognizer)

☁️ Azure Functions (Python Trigger Blob)

🔐 Azure Key Vault

📦 Azure Blob Storage

🐍 Python 3.10+

📈 Score de Confiança
Faixa	Resultado	Roteamento
0–49	Possível fraude	suspeitos/
50–79	Em análise	analise/
80–100	Autenticado	analise/
📜 Licença

MIT © 2025 Marcos Gaia


import os, io, json, re
import azure.functions as func
from azure.storage.blob import BlobServiceClient
from dateutil.parser import parse as dtparse
from azure.core.credentials import AzureKeyCredential
from azure.ai.documentintelligence import DocumentIntelligenceClient

def cpf_valid(cpf: str) -> bool:
    c = re.sub(r'\D','', cpf)
    if len(c)!=11 or c==c[0]*11: return False
    for i in [9,10]:
        s = sum(int(c[n])*(i+1-n) for n in range(i))
        d = ((s*10)%11)%10
        if d!=int(c[i]): return False
    return True

def run_checks(texto:str):
    evid = []
    score = 50
    # CPF válido
    cpfs = re.findall(r'\b\d{3}\.\d{3}\.\d{3}\-\d{2}\b|\b\d{11}\b', texto)
    if cpfs:
        ok = any(cpf_valid(c) for c in cpfs)
        evid.append({"regra":"cpf_valido","ok":ok,"amostra":cpfs[:3]})
        score += 10 if ok else -20
    # Datas não futuras / plausíveis
    for d in re.findall(r'\b\d{2}[\/\-]\d{2}[\/\-]\d{4}\b', texto):
        try:
            dt = dtparse(d, dayfirst=True)
            from datetime import datetime
            if dt.year<1900 or dt>datetime.now():
                evid.append({"regra":"data_invalida","ok":False,"valor":d})
                score -= 10
        except Exception:
            evid.append({"regra":"data_parse_fail","ok":False,"valor":d})
            score -= 5
    return max(0,min(100,score)), evid

def main(myblob: func.InputStream):
    # Config de Storage
    account = os.getenv("STORAGE_ACCOUNT")
    container_ok  = os.getenv("CONTAINER_OK","analise")
    container_bad = os.getenv("CONTAINER_BAD","suspeitos")
    container_evd = os.getenv("CONTAINER_EVID","evidencias")

    # Cliente Blob (usa connection string do app setting AzureWebJobsStorage)
    bsc = BlobServiceClient(
        account_url=f"https://{account}.blob.core.windows.net/",
        credential=os.getenv("AzureWebJobsStorage")
    )

    # Lê o blob recebido
    data = myblob.read()

    # Chama Azure AI Document Intelligence
    endpoint = os.getenv("DOCINTEL_ENDPOINT")
    key = os.getenv("DOCINTEL_KEY")
    client = DocumentIntelligenceClient(endpoint, AzureKeyCredential(key))

    # Analisa com modelo geral (prebuilt-document)
    poller = client.begin_analyze_document("prebuilt-document", data)
    result = poller.result()

    # Extrai texto concatenado
    try:
        texto = " ".join([l.content for p in result.pages for l in p.lines])
    except Exception:
        texto = ""

    # Aplica verificações simples
    score, evid = run_checks(texto)

    # Salva evidências (JSON)
    evd_client = bsc.get_container_client(container_evd).get_blob_client(myblob.name + ".json")
    evd_payload = {
        "arquivo": myblob.name,
        "score": score,
        "evidencias": evid,
        "tamanho_bytes": len(data),
    }
    evd_client.upload_blob(json.dumps(evd_payload, ensure_ascii=False, indent=2), overwrite=True)

    # Roteia o arquivo conforme score
    src = bsc.get_container_client("entrada").get_blob_client(myblob.name)
    dst_container = container_ok if score>=80 else (container_bad if score<50 else "analise")
    dst = bsc.get_container_client(dst_container).get_blob_client(myblob.name)
    dst.upload_blob(data, overwrite=True)
    # Remove da origem
    try:
        src.delete_blob()
    except Exception:
        pass

"""Ficha do APK em Markdown, comparada com o último que instalou no celular.

    python3 ficha.py <build-tools> <apk> [apk-de-referência] [número]

Termina com erro se algo que o Android confere ao atualizar não bater.
"""
import hashlib, os, re, subprocess, sys, zipfile

def ficha(tools, path):
    run = lambda *a: subprocess.run(a, capture_output=True, text=True).stdout
    badge = run(tools+"/aapt", "dump", "badging", path)
    head = re.search(r"package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", badge)
    cert = re.search(r"certificate SHA-256 digest: (\w+)", run(tools+"/apksigner", "verify", "--print-certs", path))
    libs = re.search(r"native-code: (.*)", badge)
    with open(path, "rb") as f:
        digest = hashlib.sha256(f.read()).hexdigest()
    return {
        "Tamanho em bytes": str(os.path.getsize(path)),
        "SHA-256": digest,
        "Pacote": head[1],
        "Version code": head[2],
        "Version name": head[3],
        "Assinatura (certificado)": cert[1] if cert else "não encontrada",
        "Processador": libs[1].replace("'", "") if libs else "",
        "Android mínimo e alvo": " e ".join(re.findall(r"(?:sdk|targetSdk)Version:'(\d+)'", badge)),
        "Arquivos dentro": str(len(zipfile.ZipFile(path).namelist())),
    }

tools, path = sys.argv[1:3]
new = ficha(tools, path)
ref = sys.argv[3] if len(sys.argv) > 3 else ""
old = ficha(tools, ref) if ref else {}
print("| Ficha | Este APK |" + (" Teste %s, que instalou |" % sys.argv[4] if old else ""))
print("|---|---|" + ("---|" if old else ""))
for key, value in new.items():
    print("| %s | %s |" % (key, value) + (" %s |" % old[key] if old else ""))
if old:
    wrong = [k for k in ("Pacote", "Assinatura (certificado)", "Processador", "Android mínimo e alvo") if new[k] != old[k]]
    if int(new["Version code"]) <= int(old["Version code"]):
        wrong.append("Version code")
    print("\n" + ("Diferente do que instalou: " + ", ".join(wrong) if wrong else "Mesma assinatura, pacote e processador do que instalou; versão mais nova."))
    sys.exit(1 if wrong else 0)

# Path Traversal e Upload
## Path traversal
Uso de parametro de nome de arquivo em path.join/readFile sem canonicalizacao. Sinais: ../, sequencias codificadas e leitura fora do diretorio permitido. Validar com arquivo inofensivo do laboratorio e confirmar conteudo fora do escopo de arquivos.
## File upload
Riscos: extensao/MIME confiaveis no cliente, execucao no diretorio web, sobrescrita, path no nome. Validar em laboratorio checando armazenamento e limite; nunca enviar malware real.

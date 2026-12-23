# Deserializacao insegura (PHP, Java, Python, .NET)

## Sinais
Dados controlados pelo usuario passam por `unserialize`/PHAR (PHP), ObjectInputStream/
readObject/XMLDecoder (Java), pickle/PyYAML unsafe (Python), BinaryFormatter/TypeNameHandling
(.NET) ou drivers que desserializam parametros (ex.: H2 JDBC `OTHER`). Indicadores:
uploads que geram metadados/PHAR, campos binarios/base64, endpoints com cookies ou
parametros serializados, bibliotecas com gadgets conhecidos, erros de classe/cast e
cadeias de gadget em dependencias.

## Validacao manual em laboratorio
Confirmar o formato e o consumidor em copia descartavel; usar apenas objetos
inofensivos e allowlist de tipos. Nunca reutilizar gadget de producao nem
executar comandos reais fora do laboratorio. Registrar a evidencia redigida e a
condicao de reproducao.

## Mitigacao
Evitar desserializacao de dados nao confiaveis; usar formatos de dados simples
(JSON) com validacao de schema; allowlist estrita de classes/tipos; assinatura
de mensagens; atualizar bibliotecas; isolar componentes que precisam desserializar.

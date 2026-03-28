#!/usr/bin/env bash
set -euo pipefail

OUTDIR="certs"
mkdir -p "$OUTDIR"

# --- CA ---
openssl genrsa -out "$OUTDIR/ca.key" 4096

openssl req -x509 -new -nodes \
  -key "$OUTDIR/ca.key" \
  -sha256 -days 3650 \
  -subj "/CN=Lab CA" \
  -out "$OUTDIR/ca.crt"

# --- Device (server) key + CSR ---
openssl genrsa -out "$OUTDIR/ceos.key" 2048

openssl req -new \
  -key "$OUTDIR/ceos.key" \
  -subj "/CN=ceos" \
  -out "$OUTDIR/ceos.csr"

# --- Server SAN config ---
cat > "$OUTDIR/server-san.cnf" <<EOF
[v3_req]
subjectAltName = DNS:ceos, IP:172.100.100.10
basicConstraints = CA:FALSE
keyUsage = digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
EOF

# --- Sign server cert with CA ---
openssl x509 -req \
  -in "$OUTDIR/ceos.csr" \
  -CA "$OUTDIR/ca.crt" \
  -CAkey "$OUTDIR/ca.key" \
  -CAcreateserial \
  -days 825 \
  -sha256 \
  -extfile "$OUTDIR/server-san.cnf" \
  -extensions v3_req \
  -out "$OUTDIR/ceos.crt"

# --- Client key + CSR ---
openssl genrsa -out "$OUTDIR/client.key" 2048

openssl req -new \
  -key "$OUTDIR/client.key" \
  -subj "/CN=demo-client" \
  -out "$OUTDIR/client.csr"

# --- Client extensions ---
cat > "$OUTDIR/client-ext.cnf" <<EOF
[v3_req]
basicConstraints = CA:FALSE
keyUsage = digitalSignature, keyEncipherment
extendedKeyUsage = clientAuth
EOF

# --- Sign client cert with CA ---
openssl x509 -req \
  -in "$OUTDIR/client.csr" \
  -CA "$OUTDIR/ca.crt" \
  -CAkey "$OUTDIR/ca.key" \
  -CAcreateserial \
  -days 825 \
  -sha256 \
  -extfile "$OUTDIR/client-ext.cnf" \
  -extensions v3_req \
  -out "$OUTDIR/client.crt"

echo "Done. Certs in $OUTDIR/"
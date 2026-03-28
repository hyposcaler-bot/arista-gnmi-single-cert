# Arista EOS — Single TLS Certificate for eAPI & gNMI Demo

Demonstrates using the same certificate for both eAPI (HTTPS) and gNMI on Arista cEOS via containerlab.

---

## 1. Generate CA and Device Certificate

```bash
bash ./gen-certs.sh
```

Verify the SANs:

```bash
openssl x509 -in certs/ceos.crt -noout -text | grep -A1 "Subject Alternative Name"
```

---

## 2. Start the Lab

```bash
sudo containerlab deploy
```

---

## 3. Load Certificate and Key into EOS

SCP the files to flash (AAA authorization is already configured via startup config):

```bash
scp certs/ceos.crt admin@ceos:/mnt/flash/ceos.crt
scp certs/ceos.key admin@ceos:/mnt/flash/ceos.key
```

## 4. SSH into ceos using admin@ceos, and run the following from enable:

```
copy flash:ceos.crt certificate:ceos
copy flash:ceos.key sslkey:ceos

! Clean up flash
delete flash:ceos.crt
delete flash:ceos.key
```

don't exit the switch move to the next section

---

## 5. EOS Configuration

```
configure terminal

! --- SSL profile used by both eAPI and gNMI ---
management security
   ssl profile DEMO
      certificate ceos key ceos
      no trust certificate ca

! --- eAPI ---
management api http-commands
   protocol https ssl profile DEMO
   no shutdown

! --- gNMI ---
management api gnmi
   transport grpc default
      ssl profile DEMO
   provider eos-native

end
write memory
```

---

## 5. Validate with curl (eAPI)

```bash
# eAPI request — show version
curl -s --cacert certs/ca.crt \
  --resolve ceos:443:172.100.100.10 \
  -u admin:admin \
  -X POST https://ceos:443/command-api \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"runCmds","params":{"version":1,"cmds":["show version"]},"id":1}' | python3 -m json.tool
```

---

## 6. Validate with gnmic (gNMI)

```bash
gnmic -a ceos:6030 \
  --tls-ca certs/ca.crt \
  -u admin -p admin \
  capabilities
```

Get interface counters as a quick test:

```bash
gnmic -a ceos:6030 \
  --tls-ca certs/ca.crt \
  -u admin -p admin \
  get --path "/interfaces/interface[name=Management0]/state/counters"
```

---

## 7. Cleanup

```bash
sudo containerlab destroy -c
rm -rf certs/
```
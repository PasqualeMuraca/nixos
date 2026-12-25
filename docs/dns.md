# DNS Cloudflare cifrato (con eccezione eduroam)

`modules/nixos/features/dns.nix` avvia `dnscrypt-proxy` come resolver locale:

- ascolta su `127.0.0.1:53` e `[::1]:53` (IPv4 e IPv6);
- inoltra le query a Cloudflare tramite **DoH (DNS-over-HTTPS)** su HTTPS/443 usando i server `cloudflare` e `cloudflare-ipv6`;
- richiede **DNSSEC**, server **senza log** e **senza filtri**;
- usa come bootstrap solo gli IP Cloudflare `1.1.1.1`, `1.0.0.1`, `2606:4700:4700::1111`, `2606:4700:4700::1001`;
- `ignore_system_dns = true`: non usa mai i DNS di sistema/DHCP per le proprie query;
- `networking.nameservers` è vuoto: nessun nameserver globale forzato in `/etc/resolv.conf`.

Il DNS effettivo è gestito **per profilo NetworkManager** tramite `resolvconf` (openresolv):

- I profili con `useLocalDns = true` (default: LAN di `rog`/`nitro`, Wi-Fi `casa` di `nitro`/`gerry`, Ethernet DHCP `lan-dhcp` della VM) impostano `ipv4.dns = 127.0.0.1`, `ipv6.dns = ::1` e `ignore-auto-dns = true`. Quando sono attivi, `/etc/resolv.conf` contiene solo `127.0.0.1` e `::1`, quindi tutto passa da Cloudflare DoH e i DNS DHCP vengono ignorati.
- Il profilo `eduroam` di `gerry` ha `useLocalDns = false`: nessun DNS statico in chiaro nel profilo, `ignore-auto-dns` non è attivo, quindi IP e DNS arrivano dal **DHCP/RDNSS dell'università** (IPv4 e IPv6). `dnscrypt-proxy` resta in esecuzione ma su eduroam non viene usato da `/etc/resolv.conf`.
- Ciò risolve il problema tipico di eduroam: niente IP statico e niente “private DNS”/DoH; la rete vede richieste DNS normali verso i propri resolver e i nomi interni dell'università funzionano.
- La VM usa il profilo `lan-dhcp` con `useLocalDns = true`: anche con la rete NAT di QEMU il DNS passa da `dnscrypt-proxy` e Cloudflare DoH.

Precisazione: DoH e DoT (DNS-over-TLS) sono trasporti alternativi, non si usano insieme per la stessa query; qui è scelto DoH, cifrato e supportato da Cloudflare su IPv4 e IPv6. Sui profili con DoH non c'è fallback in chiaro: se `dnscrypt-proxy` non parte, quei profili non risolvono finché non torna attivo. Su eduroam il DNS è quello dell'università (non cifrato), come previsto dalla rete.

Dopo l'installazione puoi verificare:

```bash
cat /etc/resolv.conf            # LAN/casa/VM: solo 127.0.0.1 e ::1; eduroam: DNS DHCP universitari
resolvconf -l                  # elenco per interfaccia dei DNS forniti dai profili
systemctl status dnscrypt-proxy
getent hosts example.com
```

Non usare `resolvectl`: `systemd-resolved` non è attivo su questi host (il resolver è `dnscrypt-proxy`), quindi `getent`/`dig` sono i comandi giusti.

# DNS cifrato con Cloudflare sugli host, con eccezione per eduroam:
# - dnscrypt-proxy ascolta in locale (127.0.0.1 e ::1) e inoltra via DoH
#   (DNS-over-HTTPS, HTTP/2 su TLS 443) verso Cloudflare, sia IPv4 che IPv6.
# - DNSSEC richiesto; server senza log e senza filtri.
# - I profili NetworkManager che devono usare DoH indicano esplicitamente
#   127.0.0.1 / ::1 come DNS (ignore-auto-dns = true).
# - I profili con useLocalDns = false (eduroam) NON usano questo resolver:
#   prendono IP e DNS dal DHCP/RDNSS della rete, perché eduroam spesso
#   blocca IP statici e DNS privati/DoH.
# - networking.nameservers resta vuoto: niente nameserver globale forzato
#   in /etc/resolv.conf, altrimenti verrebbe aggiunto anche su eduroam.
{ config, lib, pkgs, ... }:
{
  services.dnscrypt-proxy = {
    enable = true;
    settings = {
      listen_addresses = [
        "127.0.0.1:53"
        "[::1]:53"
      ];

      # Entrambi gli endpoint Cloudflare 1.1.1.1 (IPv4 e IPv6).
      server_names = [
        "cloudflare"
        "cloudflare-ipv6"
      ];

      ipv4_servers = true;
      ipv6_servers = true;
      dnscrypt_servers = false;
      doh_servers = true;
      odoh_servers = false;

      require_dnssec = true;
      require_nolog = true;
      require_nofilter = true;

      # Bootstrap e raggiungibilita': solo verso Cloudflare, mai DNS di sistema.
      bootstrap_resolvers = [
        "1.1.1.1:53"
        "1.0.0.1:53"
        "[2606:4700:4700::1111]:53"
        "[2606:4700:4700::1001]:53"
      ];
      ignore_system_dns = true;
      netprobe_timeout = 60;
      netprobe_address = "1.1.1.1:53";

      cache = true;
      cache_size = 4096;
    };
  };

  # Il modulo dnscrypt-proxy imposta di default networking.nameservers a
  # ["127.0.0.1"]; lo svuotiamo perché i DNS sono gestiti per-profilo da
  # NetworkManager (e su eduroam devono arrivare solo quelli del DHCP).
  networking.nameservers = lib.mkForce [ ];
}

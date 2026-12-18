# Framework\Sistema\NetTransport — note per Claude

Quarta fetta della issue #225 (2026-11-15): il trasporto UDP e' stato separato da `IdTech1\Net` **senza cambiare un byte di comportamento**. Strato **L0** (riga `'Framework\Sistema\NetTransport' = 'L0'` in `docs\Strati.psd1`): dipende solo da `System` e da Winsock; lo usano `IdTech1\Net`, `EngineSystem`, `Greed` (modulo `Games`) e il motore, e `NetTransport` non usa nessuna libreria.

**Unit** (4): `DelphiDoom.Net.Transport.Intf` (`INetTransport`, stesso GUID), `DelphiDoom.Net.Transport.Types` (`ENetException`, `TNetNodeAddress`, `NET_DEFAULT_PORT`), `DelphiDoom.Net.WinsockTransport` (`TWinsockNetTransport`) e `DelphiDoom.Net.NodeListParser` (`TNetNodeListParser`). Le ultime due sono state spostate con `git mv` e conservano il nome; le prime due sono ricavate da `Net.Intf` e `Net.Types`, che mescolavano trasporto e protocollo di Doom (il testo e' identico, solo spostato). `ENetException` e' la base comune: `Net.Types` ne deriva `ENetVersionMismatchException` e `ENetConsistencyException`.

**Resta in `IdTech1\Net`** (protocollo di Doom): `Types` (`TNetPacket`, `TNetSetupInfo`, `TNetSyncSettings`, costanti `NCMD_*`), `Intf` (codec, input locale, sincronizzazione, arbitro), `PacketCodec`, `TicSync`, `ConsistencyTracker`, `StartArbiter`, `Factory`, piu' i messaggi a bit di id Tech 4. Chi usa `INetTransport`, `ENetException`, `TNetNodeAddress` o `NET_DEFAULT_PORT` deve avere `DelphiDoom.Net.Transport.*` nei `uses`.

**Prova**: `Tests\DelphiDoom.Tests.Net` (condiviso con `IdTech1\Net`).


**Loopback (issue #254, 2026-11-17)**: `DelphiDoom.Net.LoopbackTransport` (`TNetLoopbackPair`): due `INetTransport` che sono i due capi di un filo in memoria (cio' che uno manda l'altro riceve, in ordine, senza perdite; due nodi, 0 e 1). Per un server e un client nello stesso processo (`IdTech4\Q3Host`) e per i test; non apre socket. Solo `System` (strato L0 invariato).

**Datagrammi per indirizzo (issue #254, 2026-12-14)**: `INetTransport` ha nodi fissati dalla riga di comando e scarta chi non conosce; un server che accetta chiunque usa `DelphiDoom.Net.Datagram.*`: `Types` (`TNetDatagramAddress`), `Intf` (`INetDatagramSocket`, `INetUdp`: chi non riceve un `INetUdp` non puo' aprire socket), `WinsockSocket`, `WinsockUdp`, `PeerTransport` (`INetTransport` verso un solo server, per un client). Il socket Winsock **non ha un test**: e' provato solo a mano (`docs\PROVE_A_MANO.md`, M1, "Rete").

**HTTP (issue #254, 2026-12-18)**: `DelphiDoom.Net.Http.Intf` (`INetHttp`, `INetHttpTransfer`, `TNetHttpStatus`: un file chiesto e letto a pezzi da `Poll`, mai callback da un altro thread), `DelphiDoom.Net.Http.Client` (`TNetHttpClient`) e `DelphiDoom.Net.Http.ClientTransfer` (`TNetHttpClientTransfer` su `THTTPClient.BeginGet` di `System.Net.HttpClient`, il corpo in uno stream con lucchetto; un codice >= 400 e' un fallimento come `CURLOPT_FAILONERROR`). Lo usa il download dei pk3 di `IdTech4\Q3Host`; solo `Quake3Server.dpr` crea `TNetHttpClient`. **Mai eseguito**: nessun test usa la rete (i test hanno `TFakeHttp`), prova a mano in `docs\PROVE_A_MANO.md`, M1. Strato invariato (solo RTL).

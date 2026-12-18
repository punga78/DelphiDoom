/*
 * gsgen.c - oracle of "globalservers" (issue #254): the real CL_InitServerInfo, CL_ServersResponsePacket and
 * CL_GlobalServers_f of Quake III 1.32 (cl_main.c, cut by line ranges into gsgen_real.inc by build-globalservers.sh)
 * driven by a script of cases:
 *
 *   gsgen.exe <cases file>  > Tests/Data/Q3Host/globalservers.golden.txt
 *
 * The case language (one line each, '#' comments):
 *   cmd <tokens>       CL_GlobalServers_f with Cmd_Argv = "globalservers" and the tokens
 *   restrict <n>       the value of fs_restrict
 *   packet <items>     CL_ServersResponsePacket on a datagram made of the items:
 *                        ff            four bytes 0xFF
 *                        s:<text>      the characters
 *                        b:<hex>       raw bytes
 *                        nul           a zero byte
 *                        srv:a.b.c.d:p '\' then the ip and the port big endian
 *                        many:n:a.b.c.d:p  n servers from that address, the address +1 each (as a 32 bit number)
 *                        eot           "\EOT"
 *   dump               the state of cls (counts and the three lists)
 * The buffer of the message is zeroed before each packet (the C reads up to three bytes past the end).
 * Licensed under the GNU General Public License, version 2 or later (the cut functions: Quake III Arena GPL source).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

typedef unsigned char byte;
typedef enum { qfalse, qtrue } qboolean;
typedef enum { NA_BOT, NA_BAD, NA_LOOPBACK, NA_BROADCAST, NA_IP, NA_IPX, NA_BROADCAST_IPX } netadrtype_t;
typedef enum { NS_CLIENT, NS_SERVER } netsrc_t;
typedef struct { netadrtype_t type; byte ip[4]; byte ipx[10]; unsigned short port; } netadr_t;
typedef struct { qboolean allowoverflow, overflowed, oob; byte *data; int maxsize, cursize, readcount, bit; } msg_t;

#define MAX_NAME_LENGTH 32
#define MAX_GLOBAL_SERVERS 4096
#define MAX_OTHER_SERVERS 128
#define AS_LOCAL 0
#define AS_MPLAYER 1
#define AS_GLOBAL 2
#define MASTER_SERVER_NAME "master.quake3arena.com"
#define PORT_MASTER 27950
#define MAX_MSGLEN 16384

typedef struct {
	netadr_t adr;
	char hostName[MAX_NAME_LENGTH];
	char mapName[MAX_NAME_LENGTH];
	char game[MAX_NAME_LENGTH];
	int netType, gameType, clients, maxClients, minPing, maxPing, ping;
	qboolean visible;
	int punkbuster;
} serverInfo_t;

typedef struct { byte ip[4]; unsigned short port; } serverAddress_t;

static struct {
	int masterNum, numglobalservers, nummplayerservers, numGlobalServerAddresses, pingUpdateSource;
	serverInfo_t globalServers[MAX_GLOBAL_SERVERS];
	serverAddress_t globalServerAddresses[MAX_GLOBAL_SERVERS];
	serverInfo_t mplayerServers[MAX_OTHER_SERVERS];
} cls;

static short BigShort(short l) { return (short)(((l & 0xFF) << 8) | ((l >> 8) & 0xFF)); }

static void Escaped(const char *prefix, const char *text) {
	const unsigned char *p;
	fputs(prefix, stdout);
	for (p = (const unsigned char *)text; *p; p++) {
		if (*p == '\n') fputs("\\n", stdout);
		else if (*p < 32 || *p > 126 || *p == '\\') printf("\\x%02x", *p);
		else putchar(*p);
	}
	putchar('\n');
}

static void Com_Printf(const char *fmt, ...) {
	char text[4096];
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(text, sizeof(text), fmt, ap);
	va_end(ap);
	Escaped("print: ", text);
}

static void Com_DPrintf(const char *fmt, ...) { (void)fmt; }

static int argc_;
static char argv_[64][256];
static int Cmd_Argc(void) { return argc_; }
static char *Cmd_Argv(int i) { return (i < argc_) ? argv_[i] : ""; }
static float fs_restrict;
static float Cvar_VariableValue(const char *name) { (void)name; return fs_restrict; }

static qboolean NET_StringToAdr(const char *s, netadr_t *a) {
	memset(a, 0, sizeof(*a));
	printf("resolve %s\n", s);
	return qtrue;
}

static void NET_OutOfBandPrint(netsrc_t sock, netadr_t adr, const char *format, ...) {
	char text[4096];
	va_list ap;
	(void)sock;
	va_start(ap, format);
	vsnprintf(text, sizeof(text), format, ap);
	va_end(ap);
	printf("send type=%d port=%d ", adr.type, (unsigned short)BigShort(adr.port));
	Escaped("", text);
}

#include "gsgen_real.inc"

static unsigned int Fnv(unsigned int h, const char *text) {
	const unsigned char *p;
	for (p = (const unsigned char *)text; *p; p++) {
		h ^= *p;
		h *= 16777619u;
	}
	return h;
}

static void EntryText(char *out, const netadr_t *adr, int ping, int type) {
	sprintf(out, "%d.%d.%d.%d:%d/%d/%d", adr->ip[0], adr->ip[1], adr->ip[2], adr->ip[3],
		(unsigned short)BigShort(adr->port), ping, type);
}

static void DumpList(const char *name, serverInfo_t *list, int count) {
	char text[128], first[128] = "-", last[128] = "-";
	unsigned int h = 2166136261u;
	int i;
	for (i = 0; i < count; i++) {
		EntryText(text, &list[i].adr, list[i].ping, list[i].adr.type);
		h = Fnv(Fnv(h, text), ";");
		if (i == 0) strcpy(first, text);
		strcpy(last, text);
	}
	printf("list %s n=%d fnv=%08x first=%s last=%s\n", name, count, h, first, last);
}

static void Dump(void) {
	char text[128], first[128] = "-", last[128] = "-";
	unsigned int h = 2166136261u;
	int i;
	netadr_t adr;
	printf("state master=%d global=%d mplayer=%d extra=%d source=%d\n", cls.masterNum, cls.numglobalservers,
		cls.nummplayerservers, cls.numGlobalServerAddresses, cls.pingUpdateSource);
	DumpList("global", cls.globalServers, cls.numglobalservers > 0 ? cls.numglobalservers : 0);
	DumpList("mplayer", cls.mplayerServers, cls.nummplayerservers > 0 ? cls.nummplayerservers : 0);
	for (i = 0; i < cls.numGlobalServerAddresses; i++) {
		memset(&adr, 0, sizeof(adr));
		memcpy(adr.ip, cls.globalServerAddresses[i].ip, 4);
		adr.port = cls.globalServerAddresses[i].port;
		EntryText(text, &adr, 0, 0);
		h = Fnv(Fnv(h, text), ";");
		if (i == 0) strcpy(first, text);
		strcpy(last, text);
	}
	printf("list extra n=%d fnv=%08x first=%s last=%s\n", cls.numGlobalServerAddresses, h, first, last);
}

static byte packet[MAX_MSGLEN + 16];
static int packetLength;

static void Put(byte b) { if (packetLength < MAX_MSGLEN) packet[packetLength++] = b; }

static void PutServer(unsigned int ip, int port) {
	Put('\\');
	Put((byte)(ip >> 24)); Put((byte)(ip >> 16)); Put((byte)(ip >> 8)); Put((byte)ip);
	Put((byte)(port >> 8)); Put((byte)port);
}

static unsigned int ParseIp(const char *s, int *port) {
	unsigned int a, b, c, d;
	int p = 0;
	sscanf(s, "%u.%u.%u.%u:%d", &a, &b, &c, &d, &p);
	*port = p;
	return (a << 24) | (b << 16) | (c << 8) | d;
}

static void Packet(char *items) {
	char *item;
	msg_t msg;
	netadr_t from;
	memset(packet, 0, sizeof(packet));
	packetLength = 0;
	for (item = strtok(items, " \t\r\n"); item; item = strtok(NULL, " \t\r\n")) {
		if (!strcmp(item, "ff")) { Put(0xFF); Put(0xFF); Put(0xFF); Put(0xFF); }
		else if (!strcmp(item, "nul")) Put(0);
		else if (!strcmp(item, "eot")) { Put('\\'); Put('E'); Put('O'); Put('T'); }
		else if (!strncmp(item, "s:", 2)) { const char *p; for (p = item + 2; *p; p++) Put((byte)*p); }
		else if (!strncmp(item, "b:", 2)) {
			const char *p;
			unsigned int v;
			for (p = item + 2; p[0] && p[1]; p += 2) { sscanf(p, "%2x", &v); Put((byte)v); }
		}
		else if (!strncmp(item, "srv:", 4)) { int port; unsigned int ip = ParseIp(item + 4, &port); PutServer(ip, port); }
		else if (!strncmp(item, "many:", 5)) {
			int n, port, i;
			unsigned int ip;
			char *colon;
			n = atoi(item + 5);
			colon = strchr(item + 5, ':');
			ip = ParseIp(colon + 1, &port);
			for (i = 0; i < n; i++) PutServer(ip + (unsigned int)i, port);
		}
		else { printf("bad item %s\n", item); exit(2); }
	}
	memset(&msg, 0, sizeof(msg));
	msg.data = packet;
	msg.maxsize = MAX_MSGLEN;
	msg.cursize = packetLength;
	memset(&from, 0, sizeof(from));
	CL_ServersResponsePacket(from, &msg);
}

int main(int argc, char **argv) {
	FILE *f;
	char line[65536];
	if (argc < 2 || !(f = fopen(argv[1], "r"))) {
		fprintf(stderr, "usage: gsgen <cases file>\n");
		return 2;
	}
	memset(&cls, 0, sizeof(cls));
	while (fgets(line, sizeof(line), f)) {
		char *p = line;
		size_t n = strlen(line);
		while (n > 0 && (line[n - 1] == '\n' || line[n - 1] == '\r')) line[--n] = 0;
		if (!line[0] || line[0] == '#') continue;
		printf("> %s\n", line);
		if (!strncmp(p, "cmd", 3)) {
			char *t;
			argc_ = 0;
			strcpy(argv_[argc_++], "globalservers");
			for (t = strtok(p + 3, " "); t && argc_ < 64; t = strtok(NULL, " ")) strcpy(argv_[argc_++], t);
			CL_GlobalServers_f();
		}
		else if (!strncmp(p, "restrict ", 9)) fs_restrict = (float)atof(p + 9);
		else if (!strncmp(p, "packet ", 7)) Packet(p + 7);
		else if (!strcmp(p, "dump")) Dump();
		else { printf("bad line\n"); return 2; }
	}
	fclose(f);
	return 0;
}

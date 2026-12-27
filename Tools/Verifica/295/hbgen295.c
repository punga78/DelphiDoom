/*
 * hbgen295.c - oracle of the heartbeat of an ioquake3 server to the masters (issue #295): the real
 * SV_MasterHeartbeat and SV_MasterShutdown of ioquake3 (server/sv_main.c 244-352), SV_Heartbeat_f (sv_ccmds.c
 * 1376-1378), NET_StringToAdr (qcommon/net_chan.c 629-690) and NetadrToSockadr, SockadrToNetadr,
 * Sys_SockaddrToString, NET_AdrToString, NET_AdrToStringwPort (qcommon/net_ip.c 219-258, 348-359, 463-497), cut by
 * build-heartbeat.sh into hbgen295_real.inc, compiled with the Winsock of Windows (getnameinfo prints the addresses)
 * and driven by a script of cases:
 *
 *   hbgen295.exe <cases file>  > Tests/Data/Q3Host/heartbeat-ioq3.golden.txt
 *
 * The case language (one line each, '#' comments):
 *   dedicated <n>              the value of com_dedicated
 *   netenabled <n>             the value of net_enabled (Cvar_VariableIntegerValue)
 *   gamename <text>            com_gamename
 *   time <ms>                  svs.time
 *   master <i> <text|->        Cvar_Set of sv_master<i> (1..5); "-" is the empty string; an equal value changes
 *                              nothing, a different one sets modified
 *   resolve <host> <4|6> <number|fail>  what Sys_StringToAdr answers for the host (the name without the port) in
 *                              that family: a numeric address, read with getaddrinfo(AI_NUMERICHOST)
 *   beat                       SV_MasterHeartbeat(HEARTBEAT_FOR_MASTER)
 *   shutdown                   SV_MasterShutdown
 *   heartbeatf                 SV_Heartbeat_f
 *   dump                       nextHeartbeatTime, masterResolveTime, the five cvars and their modified flags
 * Licensed under the GNU General Public License, version 2 or later (the cut functions: ioquake3, GPL v2 or later).
 */
#define _WIN32_WINNT 0x0601
#include <winsock2.h>
#include <ws2tcpip.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

typedef unsigned char byte;
typedef enum { qfalse, qtrue } qboolean;
typedef enum { NA_BAD = 0, NA_BOT, NA_LOOPBACK, NA_BROADCAST, NA_IP, NA_IP6, NA_MULTICAST6, NA_UNSPEC } netadrtype_t;
typedef enum { NS_CLIENT, NS_SERVER } netsrc_t;
typedef struct {
	netadrtype_t type;
	byte ip[4];
	byte ip6[16];
	unsigned short port;
	unsigned long scope_id;
} netadr_t;
typedef struct { char name[32]; char string[256]; int integer; qboolean modified; } cvar_t;

#define MAX_MASTER_SERVERS 5
#define MAX_STRING_CHARS 1024
#define NET_ADDRSTRMAXLEN 48
#define PORT_MASTER 27950
#define PORT_SERVER 27960
#define NET_ENABLEV4 0x01
#define NET_ENABLEV6 0x02
#define HEARTBEAT_FOR_MASTER "DarkPlaces"
#define LEGACY_MASTER_GAMENAME "Quake3Arena"
#define LEGACY_HEARTBEAT_FOR_MASTER "QuakeArena-1"
#define Com_Memset memset

static struct ipv6_mreq curgroup;

static short BigShort(short l) { return (short)(((l & 0xFF) << 8) | ((l >> 8) & 0xFF)); }

static int Q_stricmp(const char *a, const char *b) { return _stricmp(a, b); }

static void Q_strncpyz(char *dest, const char *src, int destsize) {
	strncpy(dest, src, destsize - 1);
	dest[destsize - 1] = 0;
}

static void Com_sprintf(char *dest, int size, const char *fmt, ...) {
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(dest, size, fmt, ap);
	va_end(ap);
}

static int Q_CountChar(const char *string, char tocount) {
	int count;
	for (count = 0; *string; string++)
		if (*string == tocount)
			count++;
	return count;
}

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

static struct {
	int time;
	int nextHeartbeatTime;
	int masterResolveTime[MAX_MASTER_SERVERS];
} svs;
static cvar_t com_dedicated_, com_gamename_, sv_masters_[MAX_MASTER_SERVERS];
static cvar_t *com_dedicated = &com_dedicated_;
static cvar_t *com_gamename = &com_gamename_;
static cvar_t *sv_master[MAX_MASTER_SERVERS];
static int netEnabled = 3;

static int Cvar_VariableIntegerValue(const char *name) {
	if (!strcmp(name, "net_enabled")) return netEnabled;
	printf("bad cvar %s\n", name);
	exit(2);
}

static void Cvar_Set(const char *name, const char *value) {
	int i;
	for (i = 0; i < MAX_MASTER_SERVERS; i++)
		if (!strcmp(sv_masters_[i].name, name)) {
			if (!strcmp(sv_masters_[i].string, value)) return;
			strcpy(sv_masters_[i].string, value);
			sv_masters_[i].modified = qtrue;
			return;
		}
	printf("bad cvar\n");
	exit(2);
}

static struct { char host[256]; int family; int ok; char number[256]; } table[64];
static int tableCount;

static void SockadrToNetadr(struct sockaddr *s, netadr_t *a);

static qboolean Sys_StringToAdr(const char *s, netadr_t *a, netadrtype_t family) {
	int i, fam = family == NA_IP ? 4 : 6;
	struct addrinfo hints, *res = NULL;
	printf("resolve %s %d\n", s, fam);
	for (i = 0; i < tableCount; i++)
		if (!strcmp(table[i].host, s) && table[i].family == fam) {
			if (!table[i].ok) return qfalse;
			memset(&hints, 0, sizeof(hints));
			hints.ai_family = fam == 4 ? AF_INET : AF_INET6;
			hints.ai_socktype = SOCK_DGRAM;
			hints.ai_flags = AI_NUMERICHOST;
			if (getaddrinfo(table[i].number, NULL, &hints, &res) || !res) {
				printf("bad number %s\n", table[i].number);
				exit(2);
			}
			SockadrToNetadr(res->ai_addr, a);
			freeaddrinfo(res);
			return qtrue;
		}
	return qfalse;
}

const char *NET_AdrToStringwPort(netadr_t a);

static void NET_OutOfBandPrint(netsrc_t sock, netadr_t adr, const char *format, ...) {
	char text[4096];
	va_list ap;
	(void)sock;
	va_start(ap, format);
	vsnprintf(text, sizeof(text), format, ap);
	va_end(ap);
	printf("send type=%d to=%s ", adr.type, NET_AdrToStringwPort(adr));
	Escaped("", text);
}

#include "hbgen295_real.inc"

static void Dump(void) {
	int i;
	printf("state next=%d\n", svs.nextHeartbeatTime);
	for (i = 0; i < MAX_MASTER_SERVERS; i++)
		printf("cvar %s=[%s] modified=%d resolvetime=%d\n", sv_master[i]->name, sv_master[i]->string,
			sv_master[i]->modified, svs.masterResolveTime[i]);
}

int main(int argc, char **argv) {
	FILE *f;
	char line[4096];
	int i;
	WSADATA data;
	if (argc < 2 || !(f = fopen(argv[1], "r"))) {
		fprintf(stderr, "usage: hbgen295 <cases file>\n");
		return 2;
	}
	WSAStartup(MAKEWORD(2, 2), &data);
	strcpy(com_gamename->string, LEGACY_MASTER_GAMENAME);
	for (i = 0; i < MAX_MASTER_SERVERS; i++) {
		sprintf(sv_masters_[i].name, "sv_master%d", i + 1);
		strcpy(sv_masters_[i].string, i == 0 ? "dpmaster.deathmask.net" : "");
		sv_masters_[i].modified = qtrue;
		sv_master[i] = &sv_masters_[i];
	}
	while (fgets(line, sizeof(line), f)) {
		char *p = line;
		size_t n = strlen(line);
		while (n > 0 && (line[n - 1] == '\n' || line[n - 1] == '\r')) line[--n] = 0;
		if (!line[0] || line[0] == '#') continue;
		printf("> %s\n", line);
		if (!strncmp(p, "dedicated ", 10)) com_dedicated->integer = atoi(p + 10);
		else if (!strncmp(p, "netenabled ", 11)) netEnabled = atoi(p + 11);
		else if (!strncmp(p, "gamename ", 9)) strcpy(com_gamename->string, p + 9);
		else if (!strncmp(p, "time ", 5)) svs.time = atoi(p + 5);
		else if (!strncmp(p, "master ", 7)) {
			int index = atoi(p + 7);
			char *text = strchr(p + 7, ' ') + 1;
			Cvar_Set(sv_master[index - 1]->name, strcmp(text, "-") ? text : "");
		}
		else if (!strncmp(p, "resolve ", 8)) {
			char host[256], family[16], target[256];
			sscanf(p + 8, "%255s %15s %255s", host, family, target);
			strcpy(table[tableCount].host, host);
			table[tableCount].family = atoi(family);
			table[tableCount].ok = strcmp(target, "fail") != 0;
			strcpy(table[tableCount].number, target);
			tableCount++;
		}
		else if (!strcmp(p, "beat")) SV_MasterHeartbeat(HEARTBEAT_FOR_MASTER);
		else if (!strcmp(p, "shutdown")) SV_MasterShutdown();
		else if (!strcmp(p, "heartbeatf")) SV_Heartbeat_f();
		else if (!strcmp(p, "dump")) Dump();
		else { printf("bad line\n"); return 2; }
	}
	fclose(f);
	return 0;
}

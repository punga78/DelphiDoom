/*
 * hbgen.c - oracle of the heartbeat of the server to the masters (issue #254): the real SV_MasterHeartbeat and
 * SV_MasterShutdown (sv_main.c, lines 214-287) and SV_Heartbeat_f (sv_ccmds.c, lines 631-633) of Quake III 1.32, cut
 * by build-heartbeat.sh into hbgen_real.inc and driven by a script of cases:
 *
 *   hbgen.exe <cases file>  > Tests/Data/Q3Host/heartbeat.golden.txt
 *
 * The case language (one line each, '#' comments):
 *   dedicated <n>              the value of com_dedicated (0, 1 or 2)
 *   time <ms>                  svs.time
 *   master <i> <text|->        Cvar_Set of sv_master<i> (1..5); "-" is the empty string; as Cvar_Set2 an equal value
 *                              changes nothing, a different one sets modified
 *   resolve <name> <a.b.c.d[:port]|fail>  what NET_StringToAdr will answer for the name (the port 27960 when none)
 *   beat                       SV_MasterHeartbeat
 *   shutdown                   SV_MasterShutdown
 *   heartbeatf                 SV_Heartbeat_f
 *   dump                       nextHeartbeatTime, the strings of the five cvars and their modified flags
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
typedef struct { char name[32]; char string[256]; int integer; qboolean modified; } cvar_t;

#define MAX_MASTER_SERVERS 5
#define PORT_MASTER 27950
#define PORT_SERVER 27960
#define MASTER_SERVER_NAME "master.quake3arena.com"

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

static struct { int time; int nextHeartbeatTime; } svs;
static cvar_t com_dedicated_, sv_masters_[MAX_MASTER_SERVERS];
static cvar_t *com_dedicated = &com_dedicated_;
static cvar_t *sv_master[MAX_MASTER_SERVERS];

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

static struct { char name[256]; int ok; byte ip[4]; int port; } table[64];
static int tableCount;

static qboolean NET_StringToAdr(const char *s, netadr_t *a) {
	int i;
	memset(a, 0, sizeof(*a));
	printf("resolve %s\n", s);
	for (i = 0; i < tableCount; i++)
		if (!strcmp(table[i].name, s)) {
			if (!table[i].ok) return qfalse;
			a->type = NA_IP;
			memcpy(a->ip, table[i].ip, 4);
			a->port = BigShort((short)table[i].port);
			return qtrue;
		}
	return qfalse;
}

static void NET_OutOfBandPrint(netsrc_t sock, netadr_t adr, const char *format, ...) {
	char text[4096];
	va_list ap;
	(void)sock;
	va_start(ap, format);
	vsnprintf(text, sizeof(text), format, ap);
	va_end(ap);
	printf("send type=%d ip=%d.%d.%d.%d port=%d ", adr.type, adr.ip[0], adr.ip[1], adr.ip[2], adr.ip[3],
		(unsigned short)BigShort(adr.port));
	Escaped("", text);
}

#include "hbgen_real.inc"

static void Dump(void) {
	int i;
	printf("state next=%d\n", svs.nextHeartbeatTime);
	for (i = 0; i < MAX_MASTER_SERVERS; i++)
		printf("cvar %s=[%s] modified=%d\n", sv_master[i]->name, sv_master[i]->string, sv_master[i]->modified);
}

int main(int argc, char **argv) {
	FILE *f;
	char line[4096];
	int i;
	if (argc < 2 || !(f = fopen(argv[1], "r"))) {
		fprintf(stderr, "usage: hbgen <cases file>\n");
		return 2;
	}
	for (i = 0; i < MAX_MASTER_SERVERS; i++) {
		sprintf(sv_masters_[i].name, "sv_master%d", i + 1);
		strcpy(sv_masters_[i].string, i == 0 ? MASTER_SERVER_NAME : "");
		sv_masters_[i].modified = qtrue;
		sv_master[i] = &sv_masters_[i];
	}
	while (fgets(line, sizeof(line), f)) {
		char *p = line;
		size_t n = strlen(line);
		while (n > 0 && (line[n - 1] == '\n' || line[n - 1] == '\r')) line[--n] = 0;
		if (!line[0] || line[0] == '#') continue;
		printf("> %s\n", line);
		if (!strncmp(p, "dedicated ", 10)) { com_dedicated->integer = atoi(p + 10); }
		else if (!strncmp(p, "time ", 5)) svs.time = atoi(p + 5);
		else if (!strncmp(p, "master ", 7)) {
			int index = atoi(p + 7);
			char *text = strchr(p + 7, ' ') + 1;
			Cvar_Set(sv_master[index - 1]->name, strcmp(text, "-") ? text : "");
		}
		else if (!strncmp(p, "resolve ", 8)) {
			char name[256], target[256];
			unsigned int a, b, c, d;
			int port = PORT_SERVER;
			sscanf(p + 8, "%255s %255s", name, target);
			strcpy(table[tableCount].name, name);
			table[tableCount].ok = strcmp(target, "fail") != 0;
			if (table[tableCount].ok) {
				sscanf(target, "%u.%u.%u.%u:%d", &a, &b, &c, &d, &port);
				table[tableCount].ip[0] = (byte)a; table[tableCount].ip[1] = (byte)b;
				table[tableCount].ip[2] = (byte)c; table[tableCount].ip[3] = (byte)d;
				table[tableCount].port = port;
			}
			tableCount++;
		}
		else if (!strcmp(p, "beat")) SV_MasterHeartbeat();
		else if (!strcmp(p, "shutdown")) SV_MasterShutdown();
		else if (!strcmp(p, "heartbeatf")) SV_Heartbeat_f();
		else if (!strcmp(p, "dump")) Dump();
		else { printf("bad line\n"); return 2; }
	}
	fclose(f);
	return 0;
}

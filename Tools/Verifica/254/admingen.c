/*
 * admingen.c - oracle of rcon and of the operator commands of the server (issue #254): SVC_RemoteCommand with the
 * redirection of Com_Printf, and "status", "kick", "clientkick", "say", "serverinfo", "systeminfo" and "dumpuser" of
 * Quake III 1.32, cut by build-admin.sh and driven by a script of cases:
 *
 *   admingen.exe <cases file>  > Tests/Data/Q3Host/admin.golden.txt
 *
 * The case language (one line each, '#' comments; in <text> "\n" is a newline and "\\" a backslash):
 *   time <ms>                 Com_Milliseconds and svs.time
 *   password <text|->         sv_rconPassword
 *   output <count> <text>     what every command run by rcon prints, <count> times
 *   rcon <line>               an "rcon" datagram with this line, from 10.0.0.9:1234
 *   running <0|1>             com_sv_running
 *   maxclients <n>            sv_maxclients
 *   mapname <name>
 *   client <slot> <state> <score> <ping> <qport> <rate> <lastpacket> <loopback|bot|a.b.c.d:port> [name]
 *   userinfo <slot> <text>
 *   serverinfo <text>         Cvar_InfoString( CVAR_SERVERINFO )
 *   systeminfo <text>         Cvar_InfoString( CVAR_SYSTEMINFO )
 *   cmd <line>                an operator command typed on the console
 * Licensed under the GNU General Public License, version 2 or later (the cut functions: Quake III Arena GPL source).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <ctype.h>
#include <time.h>

typedef unsigned char byte;
typedef enum { qfalse, qtrue } qboolean;
typedef enum { NA_BOT, NA_BAD, NA_LOOPBACK, NA_BROADCAST, NA_IP, NA_IPX } netadrtype_t;
typedef enum { NS_CLIENT, NS_SERVER } netsrc_t;
typedef struct { netadrtype_t type; byte ip[4]; byte ipx[10]; unsigned short port; } netadr_t;
typedef struct { char *string; int integer; } cvar_t;
typedef struct { byte *data; } msg_t;
typedef struct { int persistant[16]; } playerState_t;
typedef enum { CS_FREE, CS_ZOMBIE, CS_CONNECTED, CS_PRIMED, CS_ACTIVE } clientState_t;
typedef struct { netadr_t remoteAddress; int qport; } netchan_t;
typedef struct {
	clientState_t state; char userinfo[1024]; char name[32]; int lastPacketTime; int ping; int rate; netchan_t netchan;
} client_t;
typedef struct cmd_function_s cmd_function_t;
typedef int fileHandle_t;

#define QDECL
#define MAXPRINTMSG 4096
#define MAX_STRING_TOKENS 1024
#define MAX_STRING_CHARS 1024
#define BIG_INFO_STRING 8192
#define MAX_CLIENTS 64
#define PERS_SCORE 0
#define CVAR_SERVERINFO 4
#define CVAR_SYSTEMINFO 8
#define ERR_FATAL 0
#define Q_IsColorString(p) ( p && *(p) == '^' && *((p)+1) && *((p)+1) != '^' )
#define Com_Memset memset

static void Com_Error(int code, const char *fmt, ...) { printf("Com_Error\n"); exit(3); }
void QDECL Com_Printf(const char *fmt, ...);

static int now;
static int Com_Milliseconds(void) { return now; }

static cvar_t dedicated_ = { "1", 1 }, developer_ = { "0", 0 }, running_ = { "1", 1 }, maxclients_ = { "8", 8 };
static char mapnameText[64], passwordText[256];
static cvar_t mapname_ = { mapnameText, 0 }, password_ = { passwordText, 0 };
static cvar_t *com_dedicated = &dedicated_, *com_logfile = 0, *com_sv_running = &running_;
static cvar_t *sv_maxclients = &maxclients_, *sv_mapname = &mapname_, *sv_rconPassword = &password_;
static struct { int time; netadr_t redirectAddress; client_t clients[MAX_CLIENTS]; } svs;
static playerState_t players[MAX_CLIENTS];
static char serverinfoText[2048], systeminfoText[2048];

static fileHandle_t logfile;
static void CL_ConsolePrint(const char *s) { }
static qboolean FS_Initialized(void) { return qfalse; }
static fileHandle_t FS_FOpenFileWrite(const char *n) { return 0; }
static void FS_ForceFlush(fileHandle_t f) { }
static int FS_Write(const void *b, int n, fileHandle_t f) { return n; }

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

static void Sys_Print(const char *msg) { Escaped("print: ", msg); }

static char *va(const char *fmt, ...) {
	static char text[32000];
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(text, sizeof(text), fmt, ap);
	va_end(ap);
	return text;
}

#define Q_vsnprintf vsnprintf

void Q_strncpyz(char *dest, const char *src, int destsize);
int Q_stricmpn(const char *s1, const char *s2, int n);
int Q_stricmp(const char *s1, const char *s2);
void Q_strcat(char *dest, int size, const char *src);
char *Q_CleanStr(char *string);
#include "admin_shared.inc"
#include "admin_common.inc"
#include "admin_cmd.inc"

static const char *NET_AdrToString(netadr_t a) {
	static char s[64];
	if (a.type == NA_LOOPBACK) sprintf(s, "loopback");
	else if (a.type == NA_BOT) sprintf(s, "bot");
	else sprintf(s, "%i.%i.%i.%i:%hu", a.ip[0], a.ip[1], a.ip[2], a.ip[3], a.port);
	return s;
}

static void NET_OutOfBandPrint(netsrc_t sock, netadr_t adr, const char *fmt, ...) {
	char text[32000];
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(text, sizeof(text), fmt, ap);
	va_end(ap);
	printf("oob %s ", NET_AdrToString(adr));
	Escaped("", text);
}

static void SV_DropClient(client_t *drop, const char *reason) {
	printf("drop %d ", (int)(drop - svs.clients));
	Escaped("", reason);
	drop->state = CS_ZOMBIE;
}

static void SV_SendServerCommand(client_t *cl, const char *fmt, ...) {
	char text[32000];
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(text, sizeof(text), fmt, ap);
	va_end(ap);
	printf("command %d ", cl ? (int)(cl - svs.clients) : -1);
	Escaped("", text);
}

static playerState_t *SV_GameClientNum(int num) { return &players[num]; }
static char *Cvar_InfoString(int bit) { return bit == CVAR_SERVERINFO ? serverinfoText : systeminfoText; }

static char output[2048];
static int outputCount;
static void Cmd_ExecuteString(const char *text) {
	int i;
	Escaped("execute: ", text);
	for (i = 0; i < outputCount; i++) Com_Printf("%s", output);
}

#include "admin_server.inc"

static void Unescape(char *out, const char *in) {
	while (*in) {
		if (*in == '\\' && in[1] == 'n') { *out++ = '\n'; in += 2; }
		else if (*in == '\\' && in[1] == '\\') { *out++ = '\\'; in += 2; }
		else *out++ = *in++;
	}
	*out = 0;
}

static void ParseAddress(netadr_t *a, const char *text) {
	int ip[4], port, i;
	memset(a, 0, sizeof(*a));
	if (!strcmp(text, "loopback")) a->type = NA_LOOPBACK;
	else if (!strcmp(text, "bot")) a->type = NA_BOT;
	else {
		a->type = NA_IP;
		sscanf(text, "%d.%d.%d.%d:%d", &ip[0], &ip[1], &ip[2], &ip[3], &port);
		for (i = 0; i < 4; i++) a->ip[i] = (byte)ip[i];
		a->port = (unsigned short)port;
	}
}

static void Client(const char *args) {
	int slot, state, score, ping, qport, rate, last, used = 0;
	char address[64];
	client_t *cl;
	sscanf(args, "%d %d %d %d %d %d %d %63s%n", &slot, &state, &score, &ping, &qport, &rate, &last, address, &used);
	cl = &svs.clients[slot];
	memset(cl, 0, sizeof(*cl));
	cl->state = (clientState_t)state;
	players[slot].persistant[PERS_SCORE] = score;
	cl->ping = ping;
	cl->netchan.qport = qport;
	cl->rate = rate;
	cl->lastPacketTime = last;
	ParseAddress(&cl->netchan.remoteAddress, address);
	if (args[used] == ' ') Q_strncpyz(cl->name, args + used + 1, sizeof(cl->name));
}

static void Run(const char *line) {
	const char *name;
	Cmd_TokenizeString(line);
	name = Cmd_Argv(0);
	if (!Q_stricmp(name, "status")) SV_Status_f();
	else if (!Q_stricmp(name, "kick")) SV_Kick_f();
	else if (!Q_stricmp(name, "clientkick")) SV_KickNum_f();
	else if (!Q_stricmp(name, "say")) SV_ConSay_f();
	else if (!Q_stricmp(name, "serverinfo")) SV_Serverinfo_f();
	else if (!Q_stricmp(name, "systeminfo")) SV_Systeminfo_f();
	else if (!Q_stricmp(name, "dumpuser")) SV_DumpUser_f();
	else printf("unknown command\n");
}

int main(int argc, char **argv) {
	static char line[4096], text[4096];
	FILE *cases = fopen(argv[1], "rb");
	if (!cases) return 1;
	while (fgets(line, sizeof(line), cases)) {
		char *args;
		line[strcspn(line, "\r\n")] = 0;
		if (!line[0] || line[0] == '#') continue;
		Escaped("> ", line);
		args = strchr(line, ' ');
		if (args) *args++ = 0; else args = line + strlen(line);
		if (!strcmp(line, "time")) { now = atoi(args); svs.time = now; }
		else if (!strcmp(line, "password")) strcpy(passwordText, strcmp(args, "-") ? args : "");
		else if (!strcmp(line, "output")) {
			char *rest = strchr(args, ' ');
			outputCount = atoi(args);
			Unescape(output, rest ? rest + 1 : "");
		}
		else if (!strcmp(line, "rcon")) {
			netadr_t from;
			msg_t msg = { 0 };
			ParseAddress(&from, "10.0.0.9:1234");
			Cmd_TokenizeString(args);
			SVC_RemoteCommand(from, &msg);
		}
		else if (!strcmp(line, "running")) running_.integer = atoi(args);
		else if (!strcmp(line, "maxclients")) maxclients_.integer = atoi(args);
		else if (!strcmp(line, "mapname")) strcpy(mapnameText, args);
		else if (!strcmp(line, "client")) Client(args);
		else if (!strcmp(line, "userinfo")) {
			char *rest = strchr(args, ' ');
			Unescape(text, rest ? rest + 1 : "");
			Q_strncpyz(svs.clients[atoi(args)].userinfo, text, sizeof(svs.clients[0].userinfo));
		}
		else if (!strcmp(line, "serverinfo")) Unescape(serverinfoText, args);
		else if (!strcmp(line, "systeminfo")) Unescape(systeminfoText, args);
		else if (!strcmp(line, "cmd")) Run(args);
		else { printf("unknown case line\n"); return 2; }
	}
	return 0;
}

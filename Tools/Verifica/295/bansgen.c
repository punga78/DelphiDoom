/*
 * bansgen.c - oracle of the ban file of an ioquake3 server (issue #295): the real SV_GetPlayerByNum,
 * SV_RehashBans_f, SV_WriteBans, SV_DelBanEntryFromList, SV_ParseCIDRNotation, SV_AddBanToList, SV_DelBanFromList,
 * SV_ListBans_f, SV_FlushBans_f and the five commands (server/sv_ccmds.c), SV_IsBanned (server/sv_client.c),
 * NET_StringToAdr (qcommon/net_chan.c) and the address functions of qcommon/net_ip.c with the Winsock of Windows
 * (getaddrinfo and getnameinfo, numbers only), cut by build-bans.sh into bansgen_real.inc and driven by a script:
 *
 *   bansgen.exe <cases file>  > Tests/Data/Q3Host/bans.golden.txt
 *
 * The case language (one line each, '#' comments):
 *   running <0|1>              com_sv_running
 *   netenabled <n>             net_enabled (the family Sys_StringToSockaddr prefers for NA_UNSPEC)
 *   gamedir <text>             FS_GetCurrentGameDir
 *   banfile <text|->           sv_banFile ("-" is empty)
 *   file <path> <text|->       a file of the disk in memory: \n, \r, \0, \xHH and \\ are escapes; "-" removes it
 *   client <slot> <state> <address>  a slot of svs.clients (0 is free) with netchan.remoteAddress (a number, or
 *                              "bot", "loopback")
 *   <command> [arguments]      rehashbans, listbans, banaddr, exceptaddr, bandel, exceptdel, flushbans
 *   isbanned <address>         SV_IsBanned( address, qfalse )
 *   dump                       serverBansCount and every entry up to it: type, text, subnet, isexception
 *   show <path>                the file of the disk, escaped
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
/* net_ip.c of ioquake3 on Windows: typedef ADDRESS_FAMILY sa_family_t */
typedef ADDRESS_FAMILY sa_family_t;
typedef enum { qfalse, qtrue } qboolean;
typedef int fileHandle_t;
typedef enum { NA_BAD = 0, NA_BOT, NA_LOOPBACK, NA_BROADCAST, NA_IP, NA_IP6, NA_MULTICAST6, NA_UNSPEC } netadrtype_t;
typedef struct {
	netadrtype_t type;
	byte ip[4];
	byte ip6[16];
	unsigned short port;
	unsigned long scope_id;
} netadr_t;
typedef struct { char name[32]; char string[256]; int integer; } cvar_t;
typedef struct { netadr_t remoteAddress; } netchan_t;
typedef struct { int state; char name[32]; netchan_t netchan; } client_t;
typedef struct {
	netadr_t ip;
	int subnet;
	qboolean isexception;
} serverBan_t;

#define MAX_STRING_CHARS 1024
#define MAX_QPATH 64
#define NET_ADDRSTRMAXLEN 48
#define PORT_SERVER 27960
#define NET_ENABLEV4 0x01
#define NET_ENABLEV6 0x02
#define NET_PRIOV6 0x04
#define SERVER_MAXBANS 1024
#define MAX_CLIENTS 8
#define ARRAY_LEN(x) (sizeof(x) / sizeof(*(x)))
#define Com_Memset memset

static struct ipv6_mreq curgroup;
static serverBan_t serverBans[SERVER_MAXBANS];
static int serverBansCount = 0;
static cvar_t com_sv_running_, sv_banFile_, sv_maxclients_, net_enabled_;
static cvar_t *com_sv_running = &com_sv_running_;
static cvar_t *sv_banFile = &sv_banFile_;
static cvar_t *sv_maxclients = &sv_maxclients_;
static cvar_t *net_enabled = &net_enabled_;
static client_t clients[MAX_CLIENTS];
static struct { client_t *clients; } svs = { clients };
static char gameDir[256] = "baseoa";

static short BigShort(short l) { return (short)(((l & 0xFF) << 8) | ((l >> 8) & 0xFF)); }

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

static void EscapedBytes(const char *prefix, const unsigned char *p, int length) {
	int i;
	fputs(prefix, stdout);
	for (i = 0; i < length; i++) {
		if (p[i] == '\n') fputs("\\n", stdout);
		else if (p[i] < 32 || p[i] > 126 || p[i] == '\\') printf("\\x%02x", p[i]);
		else putchar(p[i]);
	}
	putchar('\n');
}

static void Com_Printf(const char *fmt, ...) {
	char text[4096];
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(text, sizeof(text), fmt, ap);
	va_end(ap);
	EscapedBytes("print: ", (const unsigned char *)text, (int)strlen(text));
}

static void *Z_Malloc(int size) { return calloc(1, size); }
static void Z_Free(void *p) { free(p); }

/* the arguments of the command: the line split at the blanks */
static char argBuffer[4096];
static char *argv_[64];
static int argc_;

static void Tokenize(const char *line) {
	char *p;
	strcpy(argBuffer, line);
	argc_ = 0;
	for (p = strtok(argBuffer, " "); p && argc_ < 64; p = strtok(NULL, " "))
		argv_[argc_++] = p;
}

static int Cmd_Argc(void) { return argc_; }
static char *Cmd_Argv(int arg) { static char empty[1]; return arg < argc_ ? argv_[arg] : empty; }

/* the disk in memory */
static struct { char path[256]; unsigned char data[8192]; int length; int used; } disk[16];
static struct { int file; int writing; int position; unsigned char data[8192]; int length; char path[256]; } handles[8];

static int FindFile(const char *path) {
	int i;
	for (i = 0; i < 16; i++)
		if (disk[i].used && !strcmp(disk[i].path, path)) return i;
	return -1;
}

static const char *FS_GetCurrentGameDir(void) { return gameDir; }

static long FS_BaseDir_FOpenFileRead(const char *filename, fileHandle_t *fp) {
	int file = FindFile(filename);
	printf("open %s\n", filename);
	if (file < 0) { *fp = 0; return -1; }
	handles[1].file = file;
	handles[1].position = 0;
	*fp = 1;
	return disk[file].length;
}

static int FS_Read(void *buffer, int len, fileHandle_t f) {
	int file = handles[f].file;
	int left = disk[file].length - handles[f].position;
	if (len > left) len = left;
	memcpy(buffer, disk[file].data + handles[f].position, len);
	handles[f].position += len;
	return len;
}

static fileHandle_t FS_BaseDir_FOpenFileWrite_HomeState(const char *filename) {
	handles[2].writing = 1;
	handles[2].length = 0;
	strcpy(handles[2].path, filename);
	return 2;
}

static int FS_Write(const void *buffer, int len, fileHandle_t h) {
	memcpy(handles[h].data + handles[h].length, buffer, len);
	handles[h].length += len;
	return len;
}

static void FS_FCloseFile(fileHandle_t f) {
	int file;
	if (f == 2 && handles[2].writing) {
		file = FindFile(handles[2].path);
		if (file < 0)
			for (file = 0; disk[file].used; file++);
		disk[file].used = 1;
		strcpy(disk[file].path, handles[2].path);
		memcpy(disk[file].data, handles[2].data, handles[2].length);
		disk[file].length = handles[2].length;
		handles[2].writing = 0;
		printf("write %s: ", disk[file].path);
		EscapedBytes("", disk[file].data, disk[file].length);
	}
}

/* no name leaves the machine: getaddrinfo of the real Sys_StringToSockaddr reads numbers only */
static int NumericGetaddrinfo(const char *node, const char *service, const struct addrinfo *hints,
	struct addrinfo **res) {
	struct addrinfo numeric = *hints;
	numeric.ai_flags |= AI_NUMERICHOST;
	return getaddrinfo(node, service, &numeric, res);
}
#define getaddrinfo NumericGetaddrinfo
/* the text of the error depends on the language of Windows: the port prints this one */
#define gai_strerror(error) "No such host is known."

#include "bansgen_real.inc"

static void Dump(void) {
	int i;
	printf("bans count=%d\n", serverBansCount);
	for (i = 0; i < serverBansCount; i++)
		printf("ban %d type=%d text=%s subnet=%d exception=%d\n", i, serverBans[i].ip.type,
			NET_AdrToString(serverBans[i].ip), serverBans[i].subnet, serverBans[i].isexception);
}

static int Unescape(const char *text, unsigned char *out) {
	int length = 0;
	while (*text) {
		if (text[0] == '\\' && text[1]) {
			text++;
			if (*text == 'n') out[length++] = '\n';
			else if (*text == 'r') out[length++] = '\r';
			else if (*text == '0') out[length++] = 0;
			else if (*text == 's') out[length++] = ' ';
			else if (*text == 'x') { unsigned int v; sscanf(text + 1, "%2x", &v); out[length++] = (unsigned char)v; text += 2; }
			else out[length++] = *text;
			text++;
		}
		else out[length++] = *text++;
	}
	return length;
}

int main(int argc, char **argv) {
	FILE *f;
	char line[4096];
	WSADATA data;
	if (argc < 2 || !(f = fopen(argv[1], "r"))) {
		fprintf(stderr, "usage: bansgen <cases file>\n");
		return 2;
	}
	WSAStartup(MAKEWORD(2, 2), &data);
	com_sv_running->integer = 1;
	sv_maxclients->integer = MAX_CLIENTS;
	net_enabled->integer = 3;
	strcpy(sv_banFile->string, "serverbans.dat");
	while (fgets(line, sizeof(line), f)) {
		size_t n = strlen(line);
		while (n > 0 && (line[n - 1] == '\n' || line[n - 1] == '\r')) line[--n] = 0;
		if (!line[0] || line[0] == '#') continue;
		printf("> %s\n", line);
		Tokenize(line);
		if (!argc_) continue;
		if (!strcmp(argv_[0], "running")) com_sv_running->integer = atoi(argv_[1]);
		else if (!strcmp(argv_[0], "netenabled")) net_enabled->integer = atoi(argv_[1]);
		else if (!strcmp(argv_[0], "gamedir")) strcpy(gameDir, argv_[1]);
		else if (!strcmp(argv_[0], "banfile")) strcpy(sv_banFile->string, strcmp(argv_[1], "-") ? argv_[1] : "");
		else if (!strcmp(argv_[0], "file")) {
			int file = FindFile(argv_[1]);
			if (!strcmp(argv_[2], "-")) { if (file >= 0) disk[file].used = 0; }
			else {
				if (file < 0)
					for (file = 0; disk[file].used; file++);
				disk[file].used = 1;
				strcpy(disk[file].path, argv_[1]);
				disk[file].length = Unescape(argv_[2], disk[file].data);
			}
		}
		else if (!strcmp(argv_[0], "client")) {
			int slot = atoi(argv_[1]);
			clients[slot].state = atoi(argv_[2]);
			memset(&clients[slot].netchan.remoteAddress, 0, sizeof(netadr_t));
			if (!strcmp(argv_[3], "bot")) clients[slot].netchan.remoteAddress.type = NA_BOT;
			else if (!strcmp(argv_[3], "loopback")) clients[slot].netchan.remoteAddress.type = NA_LOOPBACK;
			else if (!NET_StringToAdr(argv_[3], &clients[slot].netchan.remoteAddress, NA_UNSPEC)) {
				printf("bad client address\n");
				return 2;
			}
		}
		else if (!strcmp(argv_[0], "rehashbans")) SV_RehashBans_f();
		else if (!strcmp(argv_[0], "listbans")) SV_ListBans_f();
		else if (!strcmp(argv_[0], "banaddr")) SV_BanAddr_f();
		else if (!strcmp(argv_[0], "exceptaddr")) SV_ExceptAddr_f();
		else if (!strcmp(argv_[0], "bandel")) SV_BanDel_f();
		else if (!strcmp(argv_[0], "exceptdel")) SV_ExceptDel_f();
		else if (!strcmp(argv_[0], "flushbans")) SV_FlushBans_f();
		else if (!strcmp(argv_[0], "isbanned")) {
			netadr_t from;
			memset(&from, 0, sizeof(from));
			if (!NET_StringToAdr(argv_[1], &from, NA_UNSPEC)) { printf("bad address\n"); return 2; }
			printf("banned=%d\n", SV_IsBanned(&from, qfalse));
		}
		else if (!strcmp(argv_[0], "dump")) Dump();
		else if (!strcmp(argv_[0], "show")) {
			int file = FindFile(argv_[1]);
			if (file < 0) printf("show: none\n");
			else EscapedBytes("show: ", disk[file].data, disk[file].length);
		}
		else { printf("bad line\n"); return 2; }
	}
	fclose(f);
	return 0;
}

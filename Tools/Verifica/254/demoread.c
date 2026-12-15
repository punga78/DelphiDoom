/*
 * Oracle of the real demo files (issue #254): reads a .dm_68 / .dm_70 / .dm_71 like CL_ReadDemoMessage of
 * cl_main.c (sequence, length, bytes, length -1 at the end), hands every message to the REAL
 * CL_ParseServerMessage of cl_parse.c (Quake III 1.32, the same line ranges as Tools/Verifica/121/build-demo.sh)
 * and builds one line per message with the client state after it (the fields and hashes of the lines of
 * q3demo-golden.txt, on one line; the text of the newest command and the baselines as FNV-1a); the lines are chained
 * with FNV-1a and printed every CHECKPOINT messages.
 * Tests\Source\DelphiDoom.Tests.Net.Q3.RealDemos.pas reads the same demo with TQ3DemoReader and
 * TQ3ServerMessageParser and compares line by line.
 *   demoread.exe <demo file>
 */
#include "stubs.h"
#include "q3_types.inc"
#include "q3_parse_types.inc"

#define PACKET_BACKUP 32
#define PACKET_MASK (PACKET_BACKUP - 1)
#define MAX_PARSE_ENTITIES 2048
#define MAX_RELIABLE_COMMANDS 64
#define MAX_MAP_AREA_BYTES 32

static cvar_t cl_shownet_value = {0};
static cvar_t *cl_shownet = &cl_shownet_value;
static cvar_t showpackets_value = {0}, showdrop_value = {0}, qport_value = {0};

static jmp_buf errjmp;
static char errtext[256];
static void Com_Error(int code, const char *fmt, ...) {
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(errtext, sizeof(errtext), fmt, ap);
	va_end(ap);
	longjmp(errjmp, 1);
}
static char printbuf[4096];
static void Com_Printf(const char *fmt, ...) {
	va_list ap;
	size_t n = strlen(printbuf);
	va_start(ap, fmt);
	vsnprintf(printbuf + n, sizeof(printbuf) - n, fmt, ap);
	va_end(ap);
}
static void Q_strncpyz(char *dest, const char *src, int destsize) {
	strncpy(dest, src, destsize - 1);
	dest[destsize - 1] = 0;
}
static void NET_SendPacket(netsrc_t sock, int length, const void *data, netadr_t to) {}
static const char *NET_AdrToString(netadr_t a) { return "adr"; }

#include "q3_original.inc"

typedef struct {
	qboolean		valid;
	int				snapFlags;
	int				serverTime;
	int				messageNum;
	int				deltaNum;
	int				ping;
	byte			areamask[MAX_MAP_AREA_BYTES];
	int				cmdNum;
	playerState_t	ps;
	int				numEntities;
	int				parseEntitiesNum;
	int				serverCommandNum;
} clSnapshot_t;

typedef struct {
	int p_cmdNumber;
	int p_serverTime;
	int p_realtime;
} outPacket_t;

typedef struct {
	clSnapshot_t	snap;
	qboolean		newSnapshots;
	gameState_t		gameState;
	outPacket_t		outPackets[PACKET_BACKUP];
	clSnapshot_t	snapshots[PACKET_BACKUP];
	entityState_t	entityBaselines[MAX_GENTITIES];
	entityState_t	parseEntities[MAX_PARSE_ENTITIES];
	int				parseEntitiesNum;
} clientActive_t;

typedef struct {
	int		serverCommandSequence;
	int		serverMessageSequence;
	qboolean demowaiting;
	int		reliableAcknowledge;
	int		reliableSequence;
	int		clientNum;
	int		checksumFeed;
	int		connectPacketCount;
	char	serverCommands[MAX_RELIABLE_COMMANDS][MAX_STRING_CHARS];
	struct { int outgoingSequence; } netchan;
} clientConnection_t;

typedef struct { int realtime; } clientStatic_t;

static clientActive_t cl;
static clientConnection_t clc;
static clientStatic_t cls;

#define SHOWNET(m, s)
static void Con_Close(void) {}
static void CL_ClearState(void) { memset(&cl, 0, sizeof(cl)); }
static void CL_SystemInfoChanged(void) {}
static void FS_ConditionalRestart(int checksumFeed) {}
static void CL_InitDownloads(void) {}
static void Cvar_Set(const char *name, const char *value) {}
static void CL_ParseDownload(msg_t *msg) {}

#include "q3_parse.inc"

static unsigned fnvu(unsigned h, const byte *p, int n) {
	int i;
	for (i = 0; i < n; i++) {
		h ^= p[i];
		h *= 16777619u;
	}
	return h;
}
#define FNV_START 2166136261u

static unsigned hashConfigStrings(int *count) {
	unsigned h = FNV_START;
	int i;
	*count = 0;
	for (i = 0; i < MAX_CONFIGSTRINGS; i++) {
		if (cl.gameState.stringOffsets[i]) {
			const char *s = cl.gameState.stringData + cl.gameState.stringOffsets[i];
			byte idx[4];
			idx[0] = (byte)i; idx[1] = (byte)(i >> 8); idx[2] = 0; idx[3] = 0;
			h = fnvu(h, idx, 4);
			h = fnvu(h, (const byte *)s, (int)strlen(s) + 1);
			(*count)++;
		}
	}
	return h;
}

/* every CHECKPOINT-th message, every error and the last message are printed, each with the FNV-1a of all the lines
   (with their line feed) from the first message: the golden stays small and still says where the first difference is */
#define CHECKPOINT 64

static byte inData[MAX_MSGLEN];

int main(int argc, char **argv) {
	FILE *f;
	int index = 0, seq, len, err, n, nb, i;
	unsigned hc, hb, he;
	byte zero[sizeof(entityState_t)];
	msg_t in;
	const char *cmd;
	int maxLeft = 0, protocolShown = 0, printed = 1;
	unsigned chain = FNV_START;
	static char line[8192];
	if (argc < 2 || !(f = fopen(argv[1], "rb"))) {
		fprintf(stderr, "usage: demoread <demo>\n");
		return 2;
	}
	memset(zero, 0, sizeof(zero));
	for (;;) {
		/* CL_ReadDemoMessage */
		if (fread(&seq, 1, 4, f) != 4) { printf("end truncated %d\n", index); break; }
		if (fread(&len, 1, 4, f) != 4) { printf("end truncated %d\n", index); break; }
		/* the last message, if it is not a checkpoint */
		if (len == -1 && !printed) printf("%s chain=%08x\n", line, chain);
		if (len == -1) { printf("end ok %d\n", index); break; }
		if (len > MAX_MSGLEN || len < 0) { printf("end toolong %d\n", index); break; }
		memset(inData, 0, sizeof(inData));
		MSG_Init(&in, inData, sizeof(inData));
		if ((int)fread(inData, 1, len, f) != len) { printf("end truncated %d\n", index); break; }
		in.cursize = len;
		in.readcount = 0;
		clc.serverMessageSequence = seq;
		printbuf[0] = 0;
		err = 0;
		if (setjmp(errjmp)) err = 1;
		else CL_ParseServerMessage(&in);
		{
			char *p;
			for (p = printbuf; *p; p++)
				if (*p == '\n') *p = '|';
		}
		cmd = clc.serverCommands[clc.serverCommandSequence & (MAX_RELIABLE_COMMANDS - 1)];
		hc = hashConfigStrings(&n);
		hb = FNV_START;
		nb = 0;
		for (i = 0; i < MAX_GENTITIES; i++) {
			hb = fnvu(hb, (const byte *)&cl.entityBaselines[i], sizeof(entityState_t));
			if (memcmp(&cl.entityBaselines[i], zero, sizeof(zero))) nb++;
		}
		he = FNV_START;
		for (i = 0; i < cl.snap.numEntities; i++)
			he = fnvu(he, (const byte *)&cl.parseEntities[(cl.snap.parseEntitiesNum + i) & (MAX_PARSE_ENTITIES - 1)], sizeof(entityState_t));
		snprintf(line, sizeof(line), "m %d seq=%d len=%d err=%d prints=[%s] ack=%d scs=%d cmd=%08x dc=%d cn=%d cf=%d pe=%d cs=%d/%08x "
			"bl=%d/%08x valid=%d flags=%d time=%d msg=%d delta=%d scn=%d ne=%d pen=%d area=%08x ps=%08x ents=%08x ct=%d ping=%d",
			index, seq, len, err, printbuf, clc.reliableAcknowledge, clc.serverCommandSequence,
			fnvu(FNV_START, (const byte *)cmd, (int)strlen(cmd)), cl.gameState.dataCount, clc.clientNum, clc.checksumFeed,
			cl.parseEntitiesNum, n, hc, nb, hb, cl.snap.valid, cl.snap.snapFlags, cl.snap.serverTime, cl.snap.messageNum,
			cl.snap.deltaNum, cl.snap.serverCommandNum, cl.snap.numEntities, cl.snap.parseEntitiesNum,
			fnvu(FNV_START, cl.snap.areamask, MAX_MAP_AREA_BYTES), fnvu(FNV_START, (const byte *)&cl.snap.ps, sizeof(playerState_t)),
			he, cl.snap.ps.commandTime, cl.snap.ping);
		chain = fnvu(fnvu(chain, (const byte *)line, (int)strlen(line)), (const byte *)"\n", 1);
		printed = (index % CHECKPOINT == 0) || err;
		if (printed) printf("%s chain=%08x\n", line, chain);
		if (err) printf("error %d [%s]\n", index, errtext);
		/* sanity, on stderr (not in the golden): bytes left after svc_EOF and the protocol of the serverinfo */
		if (!err && (in.cursize - in.readcount > maxLeft || in.readcount - in.cursize > maxLeft)) maxLeft = abs(in.cursize - in.readcount);
		if (cl.gameState.stringOffsets[0] && !protocolShown) {
			const char *info = cl.gameState.stringData + cl.gameState.stringOffsets[0];
			const char *p = strstr(info, "\\protocol\\");
			fprintf(stderr, "serverinfo protocol=%d\n", p ? atoi(p + 10) : -1);
			p = strstr(info, "\\mapname\\");
			if (p) fprintf(stderr, "serverinfo mapname=%.*s\n", (int)strcspn(p + 9, "\\"), p + 9);
			protocolShown = 1;
		}
		index++;
	}
	fprintf(stderr, "largest distance between the end of the parse and the end of a message: %d bytes\n", maxLeft);
	fclose(f);
	return 0;
}

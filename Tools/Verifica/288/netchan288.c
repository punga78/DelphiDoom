/*
 * Driver of the netchan of ioquake3 (issue #288): the real Netchan_Setup, Netchan_Transmit,
 * Netchan_TransmitNextFragment and Netchan_Process of ioquake3 (q3_original.inc, built by build-netchan.sh) for the
 * legacy channel (compat, the 68 of Quake III 1.32) and for the channel of protocol 71 (the checksum
 * NETCHAN_GENCHECKSUM after the header). One text line per packet and per Netchan_Process;
 * Tests\Source\DelphiDoom.Tests.Net.Q3NetchanIoq3.pas runs the same scenarios with TQ3Netchan and compares.
 */
#include "stubs.h"
#include "q3_types.inc"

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
static void Com_Printf(const char *fmt, ...) {
}
static void Q_strncpyz(char *dest, const char *src, int destsize) {
	strncpy(dest, src, destsize - 1);
	dest[destsize - 1] = 0;
}
static int Sys_Milliseconds(void) {
	return 0;
}

#define MAX_CAPTURED 64
static struct { int sock; int length; byte data[2000]; } captured[MAX_CAPTURED];
static int capturedCount;
static void NET_SendPacket(netsrc_t sock, int length, const void *data, netadr_t to) {
	captured[capturedCount].sock = sock;
	captured[capturedCount].length = length;
	memcpy(captured[capturedCount].data, data, length);
	capturedCount++;
}
static const char *NET_AdrToString(netadr_t a) { return "adr"; }

#include "q3_original.inc"

static unsigned fnv(const byte *p, int n) {
	unsigned h = 2166136261u;
	int i;
	for (i = 0; i < n; i++) {
		h ^= p[i];
		h *= 16777619u;
	}
	return h;
}

static void hex(const byte *p, int n) {
	int i;
	for (i = 0; i < n; i++) printf("%02x", p[i]);
}

static netadr_t addr;
static netchan_t cli, srv, other;
static char mode[64];

static void pattern(byte *p, int n, int seed) {
	int i;
	for (i = 0; i < n; i++) p[i] = (byte)(seed * 31 + i * 7 + (i >> 8));
}

static void printCaptured(const char *tag) {
	int i;
	for (i = 0; i < capturedCount; i++) {
		printf("%s %s packet %d sock=%d len=%d fnv=%08x head=", mode, tag, i, captured[i].sock, captured[i].length,
			fnv(captured[i].data, captured[i].length));
		hex(captured[i].data, captured[i].length < 16 ? captured[i].length : 16);
		printf("\n");
	}
}

static byte processBuf[MAX_MSGLEN + 16];

static int process(const char *tag, netchan_t *chan, int idx) {
	msg_t m;
	int ret;
	memset(processBuf, 0, sizeof(processBuf));
	MSG_Init(&m, processBuf, MAX_MSGLEN);
	memcpy(processBuf, captured[idx].data, captured[idx].length);
	m.cursize = captured[idx].length;
	ret = Netchan_Process(chan, &m);
	printf("%s %s process %d -> %d dropped=%d in=%d fragseq=%d fraglen=%d size=%d readcount=%d fnv=%08x\n", mode, tag,
		idx, ret, chan->dropped, chan->incomingSequence, chan->fragmentSequence, chan->fragmentLength, m.cursize,
		m.readcount, fnv(m.data, m.cursize));
	return ret;
}

static void sendAll(netchan_t *chan, int len, int seed) {
	static byte payload[MAX_MSGLEN + 100];
	pattern(payload, len, seed);
	Netchan_Transmit(chan, len, payload);
	while (chan->unsentFragments) Netchan_TransmitNextFragment(chan);
}

static void scenario(int compat, int challenge) {
	int i;
	snprintf(mode, sizeof(mode), "c%d.k%d", compat, challenge);
	Netchan_Setup(NS_CLIENT, &cli, addr, 4242, challenge, compat);
	Netchan_Setup(NS_SERVER, &srv, addr, 0, challenge, compat);
	printf("%s setup sock=%d qport=%d in=%d out=%d challenge=%d compat=%d\n", mode, cli.sock, cli.qport,
		cli.incomingSequence, cli.outgoingSequence, cli.challenge, cli.compat);

	/* small messages in order, a duplicate, an empty one */
	capturedCount = 0;
	sendAll(&cli, 100, 1);
	sendAll(&cli, 0, 2);
	sendAll(&cli, 1299, 3);
	printCaptured("small");
	for (i = 0; i < capturedCount; i++) process("small", &srv, i);
	process("small.dup", &srv, 1);

	/* a big message in fragments and an exact multiple of the fragment size */
	capturedCount = 0;
	sendAll(&cli, 3000, 7);
	printCaptured("big");
	for (i = 0; i < capturedCount; i++) process("big", &srv, i);
	capturedCount = 0;
	sendAll(&cli, 2600, 8);
	printCaptured("exact");
	for (i = 0; i < capturedCount; i++) process("exact", &srv, i);

	/* the server sends to the client: no qport */
	capturedCount = 0;
	sendAll(&srv, 50, 15);
	sendAll(&srv, 2000, 16);
	printCaptured("server");
	for (i = 0; i < capturedCount; i++) process("client", &cli, i);

	/* another challenge on the server side: the packets of the client and a fragment */
	capturedCount = 0;
	sendAll(&cli, 20, 20);
	sendAll(&cli, 1500, 21);
	Netchan_Setup(NS_SERVER, &other, addr, 0, challenge + 1, compat);
	for (i = 0; i < capturedCount; i++) process("spoof", &other, i);
	/* a checksum byte changed on the right challenge */
	Netchan_Setup(NS_SERVER, &other, addr, 0, challenge, compat);
	captured[0].data[6] ^= 0x01;
	process("tamper", &other, 0);
	captured[0].data[6] ^= 0x01;
	process("tamper.fixed", &other, 0);

	/* sequences at the top of the range: the product overflows */
	srv.incomingSequence = 2147483645;
	capturedCount = 0;
	cli.outgoingSequence = 2147483646;
	sendAll(&cli, 5, 17);
	sendAll(&cli, 5, 18);
	printCaptured("wrap");
	for (i = 0; i < capturedCount; i++) process("wrap", &srv, i);
}

int main(void) {
	memset(&addr, 0, sizeof(addr));
	addr.type = NA_IP;
	addr.ip[0] = 127; addr.ip[3] = 1;
	addr.port = 27960;
	showpackets = &showpackets_value;
	showdrop = &showdrop_value;
	net_qport = &qport_value;
	net_qport->integer = 4242;
	scenario(1, 0);
	scenario(1, 12345);
	scenario(0, 0);
	scenario(0, 12345);
	scenario(0, -1);
	scenario(0, 2147483647);
	scenario(0, (int)0x80000001);
	scenario(0, -987654321);
	return 0;
}

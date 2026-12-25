// Issue #251: the channels of a LightWave object as the real Model_lwo.cpp of Doom 3 reads them, one line per value.
// Built by Build-Harness-Lwo.ps1 with the stubs of Tests\Data\Models\static\harness.
#include "precompiled.h"
#include <fstream>
#include <sstream>

idSys *idLib::sys = 0;
idCommon *idLib::common = 0;
idFileSystem *idLib::fileSystem = 0;
idCommon *common = 0;
idFileSystem *fileSystem = 0;
void idLib::Error(const char *, ...) { abort(); }
void idLib::Warning(const char *, ...) {}
void idCommon::Printf(const char *, ...) {}
void idCommon::Warning(const char *, ...) {}
void idCommon::DWarning(const char *, ...) {}
void idCommon::Error(const char *, ...) { abort(); }
void idCommon::FatalError(const char *, ...) { abort(); }
void *Mem_Alloc(const int size) { return calloc(1, size + 1); }
void *Mem_ClearedAlloc(const int size) { return calloc(1, size + 1); }
void Mem_Free(void *p) { free(p); }
void BigRevBytes(void *bp, int elsize, int elcount) {
	unsigned char *p = (unsigned char *)bp;
	for (int i = 0; i < elcount; i++, p += elsize) for (int j = 0; j < elsize / 2; j++) { unsigned char t = p[j]; p[j] = p[elsize - 1 - j]; p[elsize - 1 - j] = t; }
}
static std::string readAll(const char *n) { std::ifstream f(n, std::ios::binary); std::stringstream ss; ss << f.rdbuf(); return ss.str(); }
idFile *idFileSystem::OpenFileRead(const char *n) { idFile *f = new idFile; f->rd = readAll(n); if (f->rd.empty()) { delete f; return 0; } return f; }
void idFileSystem::CloseFile(idFile *f) { delete f; }
int idFileSystem::ReadFile(const char *, void **, ID_TIME_T *) { return -1; }
void idFileSystem::FreeFile(void *) {}
const char *idFileSystem::OSPathToRelativePath(const char *p) { return p; }

#include "Model_lwo.h"

static std::string F(float v) { unsigned u; memcpy(&u, &v, 4); char b[16]; sprintf(b, "#%08X", u); return b; }
static std::string T(const char *s) { return std::string("\"") + (s ? s : "") + "\""; }
static std::string Id(unsigned u) { char b[16]; sprintf(b, "%08X", u); return b; }
// the plug-ins do not keep the size of their data: the sizes are those of Make-LwoSamples.ps1
static std::string H(const void *p, int n) { std::string r = "x"; char b[4]; for (int i = 0; p && i < n; i++) { sprintf(b, "%02X", ((const unsigned char *)p)[i]); r += b; } return r; }
static std::string E(const lwEParam &p) { char b[64]; sprintf(b, "%s@%d", F(p.val).c_str(), p.eindex); return b; }
static std::string V(const lwVParam &p) { char b[96]; sprintf(b, "%s,%s,%s@%d", F(p.val[0]).c_str(), F(p.val[1]).c_str(), F(p.val[2]).c_str(), p.eindex); return b; }

static void Plugins(const char *what, lwPlugin *p, int size) {
	int i = 0;
	for (; p; p = p->next, i++) printf("%s %d %s %s %d %s\n", what, i, T(p->ord).c_str(), T(p->name).c_str(), p->flags, H(p->data, size).c_str());
}

static void Textures(const char *channel, lwTexture *t) {
	int i = 0;
	for (; t; t = t->next, i++) {
		printf("tex %s %d %s %s %s opac %s %d en %d neg %d axis %d\n", channel, i, T(t->ord).c_str(), Id(t->type).c_str(), Id(t->chan).c_str(),
			E(t->opacity).c_str(), t->opac_type, t->enabled, t->negative, t->axis);
		printf("map size %s center %s rotate %s fall %d %s ref %s coord %d\n", V(t->tmap.size).c_str(), V(t->tmap.center).c_str(),
			V(t->tmap.rotate).c_str(), t->tmap.fall_type, V(t->tmap.falloff).c_str(), T(t->tmap.ref_object).c_str(), t->tmap.coord_sys);
		if (t->type == ID_IMAP) {
			lwImageMap &m = t->param.imap;
			printf("imap clip %d proj %d vmap %s axis %d wrap %d %d %s %s aa %s %d pb %d stck %s amp %s\n", m.cindex, m.projection, T(m.vmap_name).c_str(), m.axis,
				m.wrapw_type, m.wraph_type, E(m.wrapw).c_str(), E(m.wraph).c_str(), F(m.aa_strength).c_str(), m.aas_flags, m.pblend, E(m.stck).c_str(), E(m.amplitude).c_str());
		}
		else if (t->type == ID_PROC) {
			lwProcedural &p = t->param.proc;
			// the data of a procedural of an LWO2 file is four bytes in the samples
			printf("proc axis %d value %s %s %s name %s data %s\n", p.axis, F(p.value[0]).c_str(), F(p.value[1]).c_str(), F(p.value[2]).c_str(), T(p.name).c_str(), H(p.data, 4).c_str());
		}
		else if (t->type == ID_GRAD) {
			lwGradient &g = t->param.grad;
			printf("grad %s %s %s %s %d\n", T(g.paramname).c_str(), T(g.itemname).c_str(), F(g.start).c_str(), F(g.end).c_str(), g.repeat);
			// 40 bytes of keys and 6 of codes in the samples
			for (int k = 0; k < 40 / (int)sizeof(lwGradKey); k++) printf("gkey %d %s %s %s %s %s\n", k, F(g.key[k].value).c_str(), F(g.key[k].rgba[0]).c_str(),
				F(g.key[k].rgba[1]).c_str(), F(g.key[k].rgba[2]).c_str(), F(g.key[k].rgba[3]).c_str());
			for (int k = 0; k < 3; k++) printf("ikey %d %d\n", k, g.ikey[k]);
		}
	}
}

static void Param(const char *name, lwTParam &p) { printf("%s %s@%d\n", name, F(p.val).c_str(), p.eindex); Textures(name, p.tex); }

int main(int argc, char **argv) {
	static idCommon theCommon; static idFileSystem theFiles;
	common = idLib::common = &theCommon; fileSystem = idLib::fileSystem = &theFiles;
	idMath::Init();
	unsigned int failID = 0; int failpos = 0;
	lwObject *o = lwGetObject(argv[1], &failID, &failpos);
	if (!o) { printf("failed %08X %d\n", failID, failpos); return 1; }
	int i = 0;
	for (lwEnvelope *e = o->env; e; e = e->next, i++) {
		printf("env %d index %d type %d name %s behavior %d %d\n", i, e->index, e->type, T(e->name).c_str(), e->behavior[0], e->behavior[1]);
		for (lwKey *k = e->key; k; k = k->next) printf("key %s %s %s tcb %s %s %s param %s %s %s %s\n", F(k->value).c_str(), F(k->time).c_str(), Id(k->shape).c_str(),
			F(k->tension).c_str(), F(k->continuity).c_str(), F(k->bias).c_str(), F(k->param[0]).c_str(), F(k->param[1]).c_str(), F(k->param[2]).c_str(), F(k->param[3]).c_str());
		Plugins("cfilter", e->cfilter, 4);
	}
	i = 0;
	for (lwClip *c = o->clip; c; c = c->next, i++) {
		std::string name, suffix, server, data = "x"; int digits = 0, flags = 0, offset = 0, start = 0, end = 0, xref = 0, lo = 0, hi = 0;
		switch (c->type) {
			case ID_STIL: name = T(c->source.still.name); break;
			case ID_ISEQ: name = T(c->source.seq.prefix); suffix = T(c->source.seq.suffix); digits = c->source.seq.digits; flags = c->source.seq.flags;
				offset = c->source.seq.offset; start = c->source.seq.start; end = c->source.seq.end; break;
			case ID_ANIM: name = T(c->source.anim.name); server = T(c->source.anim.server); data = H(c->source.anim.data, 2); break;
			case ID_XREF: name = T(c->source.xref.string); xref = c->source.xref.index; break;
			case ID_STCC: name = T(c->source.cycle.name); lo = c->source.cycle.lo; hi = c->source.cycle.hi; break;
		}
		if (name.empty()) name = "\"\""; if (suffix.empty()) suffix = "\"\""; if (server.empty()) server = "\"\"";
		printf("clip %d index %d type %s %s %s %s %s %d %d %d %d %d %d %d %d\n", i, c->index, Id(c->type).c_str(), name.c_str(), suffix.c_str(), server.c_str(), data.c_str(),
			digits, flags, offset, start, end, xref, lo, hi);
		printf("time %s %s %s cont %s brit %s satr %s hue %s gamm %s neg %d\n", F(c->start_time).c_str(), F(c->duration).c_str(), F(c->frame_rate).c_str(),
			E(c->contrast).c_str(), E(c->brightness).c_str(), E(c->saturation).c_str(), E(c->hue).c_str(), E(c->gamma).c_str(), c->negative);
		Plugins("ifilter", c->ifilter, 2);
		Plugins("pfilter", c->pfilter, 2);
	}
	i = 0;
	for (lwSurface *s = o->surf; s; s = s->next, i++) {
		printf("surf %d %s source %s color %s %s %s@%d smooth %s\n", i, T(s->name).c_str(), T(s->srcname).c_str(), F(s->color.rgb[0]).c_str(),
			F(s->color.rgb[1]).c_str(), F(s->color.rgb[2]).c_str(), s->color.eindex, F(s->smooth).c_str());
		Textures("color", s->color.tex);
		Param("lumi", s->luminosity); Param("diff", s->diffuse); Param("spec", s->specularity); Param("glos", s->glossiness);
		Param("refl", s->reflection.val); printf("reflmap %d %d %s\n", s->reflection.options, s->reflection.cindex, F(s->reflection.seam_angle).c_str());
		Param("tran", s->transparency.val); printf("tranmap %d %d %s\n", s->transparency.options, s->transparency.cindex, F(s->transparency.seam_angle).c_str());
		Param("eta", s->eta); Param("trnl", s->translucency); Param("bump", s->bump);
		printf("side %d alpha %s %d clrh %s clrf %s adtr %s shrp %s glow %s line %d %d %s\n", s->sideflags, F(s->alpha).c_str(), s->alpha_mode, E(s->color_hilite).c_str(),
			E(s->color_filter).c_str(), E(s->add_trans).c_str(), E(s->dif_sharp).c_str(), E(s->glow).c_str(), s->line.enabled, s->line.flags, E(s->line.size).c_str());
		Plugins("shader", s->shader, 4);
	}
	return 0;
}

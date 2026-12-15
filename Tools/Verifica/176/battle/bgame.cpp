// Harness for Games\Xcom\Battle (BattlescapeGame and its states): the REAL OpenXcom objects (see build.cmd) with a REAL
// Game (SDL dummy video and audio drivers), a real Mod with its resources and a real BattlescapeState/Map/Camera load a
// battle from a saved game and execute a script of orders. After every order the real BattlescapeGame::handleState runs
// until the list of states is empty; the harness writes the SavedBattleGame (YAML), the RNG seed and the names of the
// states that ran. Contains no OpenXcom code.
// usage: bgame <data> <user> <save name> <out folder> <script file|auto:<count>:<seed>>
// Orders (one per line, a tile is x y z):
//   select <unit id>                     setSelectedUnit
//   placegrenade <x> <y> <z> <type> <fuse> <owner id>   a new grenade on the floor (BattleItem) with the fuse and the previous owner
//   endturn                              BattlescapeGame::endTurn (+ the states it pushes) and the AI turn of the other side
//   explode <x> <y> <z> <type> <owner id> <tile 0/1>   an ExplosionBState of an item of the type at the voxel center of the tile
#include <yaml-cpp/yaml.h>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>
#include <fstream>
#include <sstream>
#include <algorithm>
#include <typeinfo>
#include <windows.h>
#define private public
#define protected public
#include "Engine/Game.h"
#include "Engine/State.h"
#include "Engine/Options.h"
#include "Engine/Logger.h"
#include "Engine/Exception.h"
#include "Engine/RNG.h"
#include "Engine/Screen.h"
#include "Engine/Language.h"
#include "Mod/Mod.h"
#include "Mod/RuleItem.h"
#include "Mod/Armor.h"
#include "Savegame/SavedGame.h"
#include "Savegame/SavedBattleGame.h"
#include "Savegame/Tile.h"
#include "Savegame/BattleUnit.h"
#include "Savegame/BattleItem.h"
#include "Battlescape/TileEngine.h"
#include "Battlescape/Pathfinding.h"
#include "Battlescape/BattlescapeState.h"
#include "Battlescape/BattlescapeGame.h"
#include "Battlescape/BattleState.h"
#include "Battlescape/ExplosionBState.h"
#include "Battlescape/UnitTurnBState.h"
#include "Battlescape/Map.h"
#include "Battlescape/Camera.h"
#include "Battlescape/Projectile.h"
#include "Battlescape/Particle.h"
#include "Battlescape/Explosion.h"
#include "Mod/MapDataSet.h"
#include "Mod/MapData.h"
#include "Engine/Palette.h"
#undef protected
#undef private
#undef main
using namespace OpenXcom;

static void WriteText(const std::string& path, const std::string& text) {
  std::ofstream o(path.c_str(), std::ios::binary);
  o << text;
}

static void WriteNode(const std::string& path, const YAML::Node& node) {
  YAML::Emitter out;
  out << node;
  WriteText(path, out.c_str());
}

static std::vector<std::string> Split(const std::string& line) {
  std::vector<std::string> r;
  std::istringstream s(line);
  std::string w;
  while (s >> w) r.push_back(w);
  return r;
}

static BattleUnit* FindUnit(SavedBattleGame* b, int id) {
  for (size_t i = 0; i < b->_units.size(); i++)
    if (b->_units[i]->getId() == id) return b->_units[i];
  return 0;
}

static std::string StateName(BattleState* s) {
  std::string n = typeid(*s).name();  // N8OpenXcom15ExplosionBStateE
  size_t i = 10;
  while (i < n.size() && isdigit((unsigned char)n[i])) i++;
  return n.substr(i, n.size() - i - 1);
}

static std::string g_trace;
static Map* g_map = 0;
static int g_tick = 0;

// runs the states until none is left (the end of the turn of the other side included); a guard stops a loop
static void RunStates(BattlescapeGame* bg, int guard = 3000) {
  while (guard-- > 0) {
    if (bg->_states.empty()) break;
    BattleState* f = bg->_states.front();
    g_trace += f ? StateName(f) : std::string("EndTurn");
    if (f && StateName(f) == "ProjectileFlyBState") {
      Projectile* pr = g_map->getProjectile();
      if (pr) { Position pp = pr->getPosition(); char tb[96]; snprintf(tb, sizeof tb, "[%d/%d/%d n=%d]", pp.x, pp.y, pp.z, (int)pr->_trajectory.size()); g_trace += tb; } else g_trace += "[none]";
    }
    if (f && StateName(f) == "ExplosionBState") { ExplosionBState* ex = (ExplosionBState*)f; char tb[96]; snprintf(tb, sizeof tb, "[p=%d aoe=%d c=%d/%d/%d]", ex->_power, ex->_areaOfEffect ? 1 : 0, ex->_center.x, ex->_center.y, ex->_center.z); g_trace += tb; }
    g_trace += "@" + std::to_string((unsigned long long)RNG::getSeed());
    g_trace += "\n";
    bg->handleState();
    if (++g_tick % 3 == 0) g_map->animate(false);  // the animation timer of the game runs about every third tick of the states (UFO doors open with it)
    if (g_map->getBlastFlash()) g_map->draw();  // the real loop draws after every tick: drawTerrain ends the blast flash
  }
  if (guard <= 0) g_trace += "GUARD\n";
}

// the idle loop of the game: the states run, then think() looks for falling units (the player's side only: the
// AI turn is not part of the checks yet) and so on until nothing is left
static void Settle(BattlescapeGame* bg, SavedBattleGame* b) {
  RunStates(bg);
  for (int i = 0; i < 100 && b->getSide() == FACTION_PLAYER; i++) {
    bg->think();
    if (bg->_states.empty()) break;
    RunStates(bg);
  }
}

static int g_steps = 0;
static bool g_dumpMap = false;

// the pixels of the map after Map::draw(): width, height (32 bit) and the indexes of the colors, row by row
static void DumpMap(const std::string& path, SavedBattleGame* b) {
  // the animation of the breathing of the units under water uses the seedless RNG: not compared
  for (size_t i = 0; i < b->_units.size(); i++) b->_units[i]->_breathFrame = 0;
  BattleUnit* sel = b->getSelectedUnit();
  // when no terrain is drawn (the screen of the hidden movement) there is no file
  if (!(sel == 0 || sel->getVisible() || b->getDebugMode())) return;
  {
    std::string t;
    for (size_t i = 0; i < b->_units.size(); i++) {
      BattleUnit* u = b->_units[i];
      char tb[200];
      snprintf(tb, sizeof tb, "%d f=%d pos=%d/%d/%d dir=%d st=%d routine=%d recolor=", u->getId(), (int)u->getFaction(), u->getPosition().x, u->getPosition().y, u->getPosition().z, u->getDirection(), (int)u->getStatus(), u->getArmor()->getDrawingRoutine());
      t += tb;
      for (size_t k = 0; k < u->_recolor.size(); k++) t += std::to_string(u->_recolor[k].first) + ">" + std::to_string(u->_recolor[k].second) + ",";
      t += "\n";
    }
    WriteText(path + ".units", t);
  }
  g_map->cacheUnits();
  g_map->invalidate();
  g_map->draw();
  {
    // what the drawing reads from every tile: shade, discovered, frames of the parts, smoke, fire, top item
    std::string t;
    for (int i = 0; i < b->getMapSizeXYZ(); i++) {
      Tile* tl = b->_tiles[i];
      char tb[400];
      std::string sp;
      for (int p = 0; p < 4; p++) {
        if (p) sp += "/";
        if (tl->_objects[p]) sp += tl->_objects[p]->getDataset()->getName() + ":" + std::to_string(tl->_objects[p]->getSprite(tl->_currentFrame[p]));
        else sp += "-";
      }
      snprintf(tb, sizeof tb, "%d s=%d d=%d f=%d/%d/%d/%d sm=%d fi=%d it=%d sp=%s\n", i, tl->getShade(), tl->isDiscovered(2) ? 1 : 0, tl->_currentFrame[0], tl->_currentFrame[1], tl->_currentFrame[2], tl->_currentFrame[3], tl->getSmoke(), tl->getFire(), tl->getTopItemSprite(), sp.c_str());
      t += tb;
    }
    // the particles of the vapor (their jitter comes from RNG::seedless: not reproducible, so they are dumped)
    for (int i = 0; i < b->getMapSizeXYZ(); i++) {
      std::list<Particle*>* pc = b->_tiles[i]->getParticleCloud();
      for (std::list<Particle*>::iterator it = pc->begin(); it != pc->end(); ++it) {
        char tb[200];
        snprintf(tb, sizeof tb, "p %d %.9g %.9g %.9g %d %d\n", i, (double)(*it)->_xOffset, (double)(*it)->_yOffset, (double)(*it)->_density, (int)(*it)->_color, (int)(*it)->_opacity);
        t += tb;
      }
    }
    {
      char cb[200];
      snprintf(cb, sizeof cb, "c %d side=%d selected=%d\n", (int)g_map->getCursorType(), (int)b->getSide(), b->getSelectedUnit() ? b->getSelectedUnit()->getId() : -1);
      t += cb;
    }
    WriteText(path + ".tiles", t);
    // the transparency table of the depth and the palette it was made from (once per scenario)
    std::string folder = path.substr(0, path.find_last_of("/\\"));
    if (b->getDepth() >= 0 && b->getDepth() < (int)g_map->_game->getMod()->getLUTs()->size()) {
      const std::vector<Uint8>& lut = g_map->_game->getMod()->getLUTs()->at(b->getDepth());
      std::string d((const char*)(lut.empty() ? "" : (const char*)&lut[0]), lut.size());
      WriteText(folder + "/lut.bin", d);
      static const char* palNames[] = { "PAL_BATTLESCAPE", "PAL_BATTLESCAPE_1", "PAL_BATTLESCAPE_2", "PAL_BATTLESCAPE_3" };
      Palette* pal = g_map->_game->getMod()->getPalette(palNames[b->getDepth() & 3], false);
      if (pal) {
        std::string pd;
        for (int c = 0; c < 256; c++) { SDL_Color* col = pal->getColors(c); pd.push_back((char)col->r); pd.push_back((char)col->g); pd.push_back((char)col->b); }
        WriteText(folder + "/battle.pal", pd);
      }
    }
  }
  SDL_Surface* s = g_map->getSurface();
  std::string data;
  int w = s->w, h = s->h;
  data.append((const char*)&w, 4);
  data.append((const char*)&h, 4);
  for (int y = 0; y < h; y++) data.append((const char*)s->pixels + y * s->pitch, w);
  WriteText(path, data);
}

// executes one order of the script and writes stepNNN.yml and stepNNN.txt
static void ExecuteOrder(Game* game, BattlescapeState* bs, const std::string& out, int n, const std::string& line) {
  SavedBattleGame* b = game->getSavedGame()->getSavedBattle();
  BattlescapeGame* bg = bs->getBattleGame();
  g_map = bs->getMap();
  Mod* mod = game->getMod();
  {
    std::vector<std::string> w = Split(line);
    if (w.empty()) return;
    g_trace = "# " + line + "\n";
    try {
      if (w[0] == "select") {
        b->setSelectedUnit(FindUnit(b, atoi(w[1].c_str())));
      } else if (w[0] == "placegrenade") {
        Position p(atoi(w[1].c_str()), atoi(w[2].c_str()), atoi(w[3].c_str()));
        BattleItem* it = new BattleItem(mod->getItem(w[4], true), b->getCurrentItemId());
        it->setFuseTimer(atoi(w[5].c_str()));
        it->setPreviousOwner(FindUnit(b, atoi(w[6].c_str())));
        b->getTile(p)->addItem(it, mod->getInventory("STR_GROUND", true));
        b->getItems()->push_back(it);
      } else if (w[0] == "explode") {
        Position p(atoi(w[1].c_str()), atoi(w[2].c_str()), atoi(w[3].c_str()));
        BattleItem* it = new BattleItem(mod->getItem(w[4], true), b->getCurrentItemId());
        Position c(p.x * 16 + 8, p.y * 16 + 8, p.z * 24 + 10);
        bg->statePushBack(new ExplosionBState(bg, c, it, FindUnit(b, atoi(w[5].c_str())), atoi(w[6].c_str()) ? b->getTile(p) : 0));
      } else if (w[0] == "walk" || w[0] == "shoot" || w[0] == "throw" || w[0] == "kneel" || w[0] == "turn") {
        // what the player does with the mouse: select a soldier, choose the action, click on the map (primaryAction)
        BattleUnit* u = FindUnit(b, atoi(w[1].c_str()));
        b->setSelectedUnit(u);
        BattleAction* a = &bg->_currentAction;
        a->targeting = false;
        a->type = BA_NONE;
        a->actor = u;
        a->weapon = 0;
        a->waypoints.clear();
        a->autoShotCounter = 0;
        size_t at = 2;
        if (w[0] == "shoot" || w[0] == "throw") {
          if (w[0] == "shoot") {
            a->type = (BattleActionType)atoi(w[at++].c_str());
            a->weapon = u->getMainHandWeapon();
          } else {
            a->type = BA_THROW;
            a->weapon = u->getGrenadeFromBelt();
            if (a->weapon) a->weapon->setFuseTimer(0);
          }
          a->TU = a->weapon ? u->getActionTUs(a->type, a->weapon) : 0;
          a->targeting = a->weapon != 0;
        }
        if (w[0] == "kneel") {
          bg->kneel(u);
        } else if (w[0] == "turn") {
          // the turn of a unit towards a tile (the right click on the map)
          Position t(atoi(w[2].c_str()), atoi(w[3].c_str()), atoi(w[4].c_str()));
          a->target = t;
          bg->statePushBack(new UnitTurnBState(bg, *a));
        } else if (w[0] != "shoot" || a->weapon) {
          if (w[0] != "throw" || a->weapon)
            bg->primaryAction(Position(atoi(w[at].c_str()), atoi(w[at + 1].c_str()), atoi(w[at + 2].c_str())));
        }
      } else if (w[0] == "endturn") {
        bg->_endTurnRequested = true;
        bg->statePushBack(0);
      } else if (w[0] == "place") {
        // a unit is put on a free tile (the old tiles are emptied first: setUnitPosition does not do it)
        BattleUnit* u = FindUnit(b, atoi(w[1].c_str()));
        Position p(atoi(w[2].c_str()), atoi(w[3].c_str()), atoi(w[4].c_str()));
        if (u && b->setUnitPosition(u, p, true)) {
          int size = u->getArmor()->getSize();
          for (int x = size - 1; x >= 0; x--)
            for (int y = size - 1; y >= 0; y--) {
              Tile* t = b->getTile(u->getPosition() + Position(x, y, 0));
              if (t && t->getUnit() == u) t->setUnit(0);
            }
          b->setUnitPosition(u, p);
          b->getTileEngine()->recalculateFOV();
        } else g_trace += "PLACEFAILED\n";
      } else if (w[0] == "melee") {
        // the menu of the actions (ActionMenuState::btnActionMenuItemClick) for a hit, then handleNonTargetAction
        BattleUnit* u = FindUnit(b, atoi(w[1].c_str()));
        if (u) {
          b->setSelectedUnit(u);
          BattleAction* a = &bg->_currentAction;
          a->targeting = false;
          a->actor = u;
          a->weapon = u->getMeleeWeapon();
          a->waypoints.clear();
          a->result = "";
          a->type = BA_HIT;
          if (a->weapon) {
            a->TU = u->getActionTUs(BA_HIT, a->weapon);
            std::string usable = b->getItemUsable(a->weapon);
            if (!usable.empty()) a->result = usable;
            else if (a->TU > u->getTimeUnits()) a->result = "STR_NOT_ENOUGH_TIME_UNITS";
            else if (!b->getTileEngine()->validMeleeRange(u->getPosition(), u->getDirection(), u, 0, &a->target)) a->result = "STR_THERE_IS_NO_ONE_THERE";
            if (!a->result.empty()) a->type = BA_NONE;
            bg->handleNonTargetAction();
          } else g_trace += "NOWEAPON\n";
        }
      } else if (w[0] == "psi") {
        // the psi button, then a click on the target
        BattleUnit* u = FindUnit(b, atoi(w[1].c_str()));
        if (u && u->getSpecialWeapon(BT_PSIAMP)) {
          b->setSelectedUnit(u);
          BattleAction* a = &bg->_currentAction;
          a->targeting = false;
          a->type = BA_NONE;
          a->actor = u;
          a->weapon = 0;
          a->waypoints.clear();
          bg->psiButtonAction();
          a->type = (BattleActionType)atoi(w[2].c_str());
          bg->primaryAction(Position(atoi(w[3].c_str()), atoi(w[4].c_str()), atoi(w[5].c_str())));
        } else g_trace += "NOPSI\n";
      } else if (w[0] == "setmorale") {
        BattleUnit* u = FindUnit(b, atoi(w[1].c_str()));
        if (u) u->moraleChange(atoi(w[2].c_str()) - u->getMorale());
      } else if (w[0] == "debug") {
        // SavedBattleGame::setDebugMode: every tile discovered and every unit drawn (the sprites of the aliens)
        b->setDebugMode();
      } else if (w[0] == "pose") {
        // a unit in a pose that the drawing routines tell apart, with the methods of BattleUnit that the states call:
        //   pose <id> face <dir> | pose <id> aim | pose <id> fall <steps> | pose <id> walk <steps> <x> <y> <z>
        BattleUnit* u = FindUnit(b, atoi(w[1].c_str()));
        if (u) {
          if (w[2] == "face") u->setDirection(atoi(w[3].c_str()));
          else if (w[2] == "aim") u->aim(true);
          else if (w[2] == "fall") { u->startFalling(); for (int k = 0; k < atoi(w[3].c_str()); k++) u->keepFalling(); }
          else if (w[2] == "walk") {
            Tile* below = b->getTile(u->getPosition() + Position(0, 0, -1));
            u->startWalking(u->getDirection(), Position(atoi(w[4].c_str()), atoi(w[5].c_str()), atoi(w[6].c_str())), below, true);
            for (int k = 0; k < atoi(w[3].c_str()); k++) u->keepWalking(below, true);
          }
          u->setCache(0);
        }
      } else if (w[0] == "camera") {
        // the camera centers on a tile (no redraw)
        g_map->getCamera()->centerOnPosition(Position(atoi(w[1].c_str()), atoi(w[2].c_str()), atoi(w[3].c_str())), false);
      } else if (w[0] == "viewlevel") {
        g_map->getCamera()->setViewLevel(atoi(w[1].c_str()));
      } else if (w[0] == "explosion") {
        // a sprite of the animation of an explosion, a bullet hit or a melee hit at a voxel: explosion vx vy vz frame delay big hit
        g_map->_explosions.push_back(new Explosion(Position(atoi(w[1].c_str()), atoi(w[2].c_str()), atoi(w[3].c_str())), atoi(w[4].c_str()), atoi(w[5].c_str()), atoi(w[6].c_str()) != 0, atoi(w[7].c_str()) != 0));
        g_map->_explosionInFOV = true;
      } else if (w[0] == "animexplosions") {
        // one step of the list, as ExplosionBState::think does it
        for (std::list<Explosion*>::iterator it = g_map->_explosions.begin(); it != g_map->_explosions.end();) {
          if (!(*it)->animate()) { delete *it; it = g_map->_explosions.erase(it); } else ++it;
        }
      } else if (w[0] == "flash") {
        g_map->_flashScreen = true;
        g_map->_explosionInFOV = true;
      } else if (w[0] == "dumpmap") {
        g_dumpMap = true;
      } else if (w[0] == "init") {
        // BattlescapeState::init after the screen of the next turn
        bg->init();
      } else if (w[0] == "aiturn") {
        // the other side plays: think() chooses the AI actions until it ends its turn
        int guard = 2000;
        while (b->getSide() != FACTION_PLAYER && guard-- > 0) {
          bg->think();
          RunStates(bg);
        }
        if (guard <= 0) g_trace += "AIGUARD\n";
      }
      if (w[0] != "aiturn") Settle(bg, b);
      if (w[0] == "endturn" && getenv("BGAME_AI")) {
        // the other side plays: think() chooses the AI actions until it ends its turn
        int guard = 2000;
        while (b->getSide() != FACTION_PLAYER && guard-- > 0) {
          bg->think();
          RunStates(bg);
        }
      }
    } catch (Exception& e) {
      g_trace += std::string("EXCEPTION ") + e.what() + "\n";
    }
    char name[64];
    snprintf(name, sizeof name, "/step%03d", (int)n);
    WriteNode(out + name + ".yml", b->save());
    std::ostringstream t;
    t << g_trace << "seed=" << RNG::getSeed() << " side=" << (int)b->getSide() << " turn=" << b->getTurn() << "\n";
    WriteText(out + name + ".txt", t.str());
    if (g_dumpMap) { g_dumpMap = false; DumpMap(out + name + ".map", b); }
  }
}

// the orders of an automatic script are chosen with a generator of the harness (not RNG): the battle keeps its own seed
static unsigned long long g_pick = 1;
static int Pick(int n) {
  g_pick = g_pick * 6364136223846793005ULL + 1442695040888963407ULL;
  return n <= 0 ? 0 : (int)((g_pick >> 33) % (unsigned long long)n);
}

static std::string Num(int v) { return std::to_string(v); }

// the orders of a "live" script (auto:<count>:<seed>:x) are chosen from the state the battle has NOW: melee next to an
// enemy, psionics, low morale before a turn change, a whole turn of the AI
static std::vector<std::string> GenerateLiveCore(SavedBattleGame* b) {
  std::vector<std::string> r;
  std::vector<BattleUnit*>& units = b->_units;
  std::vector<BattleUnit*> alive, mine;
  for (size_t i = 0; i < units.size(); i++) {
    if (units[i]->isOut()) continue;
    alive.push_back(units[i]);
    if (units[i]->getFaction() == FACTION_PLAYER) mine.push_back(units[i]);
  }
  if (b->getSide() != FACTION_PLAYER) { r.push_back("aiturn"); r.push_back("init"); return r; }
  if (alive.empty() || mine.empty()) { r.push_back("endturn"); r.push_back("aiturn"); r.push_back("init"); return r; }
  int mode = Pick(100);
  if (mode < 30) {
    // melee: an actor with a melee weapon is put next to an enemy (of another faction), turns to it and hits
    std::vector<BattleUnit*> fighters;
    for (size_t i = 0; i < alive.size(); i++) if (alive[i]->getMeleeWeapon()) fighters.push_back(alive[i]);
    BattleUnit* s = fighters.empty() ? alive[0] : fighters[Pick((int)fighters.size())];
    std::vector<BattleUnit*> foes;
    for (size_t i = 0; i < alive.size(); i++) if (alive[i]->getFaction() != s->getFaction()) foes.push_back(alive[i]);
    BattleUnit* e = foes.empty() ? s : foes[Pick((int)foes.size())];
    if (s != e && s->getFaction() != e->getFaction() && s->getMeleeWeapon()) {
      int start = Pick(8);
      for (int k = 0; k < 8; k++) {
        int d = (start + k) % 8;
        static const int dx[8] = {0, 1, 1, 1, 0, -1, -1, -1}, dy[8] = {-1, -1, 0, 1, 1, 1, 0, -1};
        Position p = e->getPosition() + Position(dx[d], dy[d], 0);
        if (b->getTile(p) && b->setUnitPosition(s, p, true) && p != s->getPosition()) {
          r.push_back("place " + Num(s->getId()) + " " + Num(p.x) + " " + Num(p.y) + " " + Num(p.z));
          r.push_back("turn " + Num(s->getId()) + " " + Num(e->getPosition().x) + " " + Num(e->getPosition().y) + " " + Num(e->getPosition().z));
          break;
        }
      }
      r.push_back("melee " + Num(s->getId()));
    } else {
      r.push_back("kneel " + Num(mine[Pick((int)mine.size())]->getId()));
    }
  } else if (mode < 45) {
    // psionics: a unit with a psi amplifier panics or controls a unit of another faction
    std::vector<BattleUnit*> psi;
    for (size_t i = 0; i < alive.size(); i++) if (alive[i]->getSpecialWeapon(BT_PSIAMP)) psi.push_back(alive[i]);
    if (!psi.empty()) {
      BattleUnit* s = psi[Pick((int)psi.size())];
      std::vector<BattleUnit*> targets;
      for (size_t i = 0; i < alive.size(); i++) if (alive[i]->getFaction() != s->getFaction()) targets.push_back(alive[i]);
      if (!targets.empty()) {
        BattleUnit* t = targets[Pick((int)targets.size())];
        r.push_back("psi " + Num(s->getId()) + " " + Num(Pick(2) ? BA_PANIC : BA_MINDCONTROL) + " " + Num(t->getPosition().x) + " " + Num(t->getPosition().y) + " " + Num(t->getPosition().z));
      }
    }
    if (r.empty()) r.push_back("endturn"), r.push_back("aiturn"), r.push_back("init");
  } else if (mode < 60) {
    // low morale, then a change of turn: the units panic or go berserk
    for (int k = 0; k < 3; k++) {
      BattleUnit* u = alive[Pick((int)alive.size())];
      r.push_back("setmorale " + Num(u->getId()) + " " + Num(Pick(30)));
    }
    r.push_back("endturn"); r.push_back("aiturn"); r.push_back("init");
  } else if (mode < 75) {
    r.push_back("endturn"); r.push_back("aiturn"); r.push_back("init");
  } else {
    BattleUnit* s = mine[Pick((int)mine.size())];
    Position farpos = s->getPosition() + Position(Pick(15) - 7, Pick(15) - 7, 0);
    int kind = Pick(100);
    if (kind < 45 && b->getTile(farpos)) r.push_back("walk " + Num(s->getId()) + " " + Num(farpos.x) + " " + Num(farpos.y) + " " + Num(farpos.z));
    else if (kind < 80 && s->getMainHandWeapon() && b->getTile(farpos)) r.push_back("shoot " + Num(s->getId()) + " " + Num(BA_SNAPSHOT + Pick(3)) + " " + Num(farpos.x) + " " + Num(farpos.y) + " " + Num(farpos.z));
    else r.push_back("kneel " + Num(s->getId()));
  }
  return r;
}

// the live orders, with now and then a look at the map from a random unit (and level) before them (DUMPMAPS=0: none)
static std::vector<std::string> GenerateLive(SavedBattleGame* b) {
  std::vector<std::string> r;
  std::vector<BattleUnit*>& units = b->_units;
  if (!getenv("DUMPMAPS") && !units.empty() && Pick(100) < 40) {
    BattleUnit* c = units[Pick((int)units.size())];
    r.push_back("camera " + Num(c->getPosition().x) + " " + Num(c->getPosition().y) + " " + Num(c->getPosition().z));
    if (Pick(4) == 0) r.push_back("viewlevel " + Num(Pick(b->getMapSizeZ())));
    r.push_back("dumpmap");
  }
  std::vector<std::string> core = GenerateLiveCore(b);
  r.insert(r.end(), core.begin(), core.end());
  return r;
}

int main(int argc, char** argv) {
  if (argc < 6) { fprintf(stderr, "usage: bgame <data> <user> <save> <out> <script|auto:count:seed>\n"); return 2; }
  _putenv("SDL_VIDEODRIVER=dummy");
  _putenv("SDL_AUDIODRIVER=dummy");
  std::string data = argv[1], user = argv[2], save = argv[3], out = argv[4], scriptArg = argv[5];
  static char a0[] = "bgame", a1[] = "-data", a3[] = "-user", a5[] = "-cfg";
  std::string cfg = user;
  char* args[] = {a0, a1, (char*)data.c_str(), a3, (char*)user.c_str(), a5, (char*)cfg.c_str()};
  Logger::reportingLevel() = LOG_ERROR;
  if (!Options::init(7, args)) return 3;
  try {
    Options::updateMods();
    Game* game = new Game("bgame");
    State::setGamePtr(game);
    Options::baseXResolution = Options::displayWidth;
    Options::baseYResolution = Options::displayHeight;
    game->loadMods();
    game->loadLanguages();
    SavedGame* s = new SavedGame();
    s->load(save, game->getMod());
    game->setSavedGame(s);
    SavedBattleGame* b = s->getSavedBattle();
    if (!b) { fprintf(stderr, "no battle in the saved game\n"); return 4; }
    b->loadMapResources(game->getMod());
    // the look (colors of face, hair, utile, rank) of the aliens and the civilians comes from std::rand in the
    // constructor: not reproducible, the port uses look 0 (and the rank of the alien): so does the harness
    {
      static const char* ranks[7] = {"STR_LIVE_SOLDIER", "STR_LIVE_ENGINEER", "STR_LIVE_MEDIC", "STR_LIVE_NAVIGATOR", "STR_LIVE_LEADER", "STR_LIVE_COMMANDER", "STR_LIVE_TERRORIST"};
      for (size_t i = 0; i < b->_units.size(); i++) {
        BattleUnit* u = b->_units[i];
        if (u->getGeoscapeSoldier()) continue;
        int general = 0;
        if (u->getOriginalFaction() == FACTION_HOSTILE)
          for (int k = 0; k < 7; k++) if (u->getRankString() == ranks[k]) { general = k; break; }
        u->_recolor.clear();
        u->setRecolor(0, 0, general);
      }
    }
    // Tile::load takes the offset of the animation of fire and smoke from std::rand (not reproducible): 0
    for (int i = 0; i < b->getMapSizeXYZ(); i++) b->_tiles[i]->_animationOffset = 0;
    BattlescapeState* bs = new BattlescapeState();
    b->setBattleState(bs);
    game->pushState(bs);
    bs->init();
    std::vector<std::string> script;
    int liveCount = 0;
    if (scriptArg.compare(0, 5, "auto:") == 0) {
      int count = 10;
      unsigned long long seed = 1;
      sscanf(scriptArg.c_str(), "auto:%d:%llu", &count, &seed);
      g_pick = seed;
      if (scriptArg.size() > 2 && scriptArg.compare(scriptArg.size() - 2, 2, ":x") == 0) { liveCount = count; count = 0; }
      std::vector<std::string> grenades;
      const std::vector<std::string>& items = game->getMod()->getItemsList();
      for (size_t i = 0; i < items.size(); i++) {
        RuleItem* r = game->getMod()->getItem(items[i]);
        if (r && r->getBattleType() == BT_GRENADE) grenades.push_back(items[i]);
      }
      std::vector<BattleUnit*>& units = b->_units;
      for (int k = 0; k < count; k++) {
        std::ostringstream o;
        int what = Pick(6);
        BattleUnit* u = units[Pick((int)units.size())];
        Position p = u->getPosition() + Position(Pick(5) - 2, Pick(5) - 2, 0);
        const std::string& g = grenades[Pick((int)grenades.size())];
        int fuse = Pick(2);
        // a soldier of the player for the orders of the mouse
        std::vector<BattleUnit*> mine;
        for (size_t q = 0; q < units.size(); q++)
          if (units[q]->getFaction() == FACTION_PLAYER && !units[q]->isOut()) mine.push_back(units[q]);
        BattleUnit* s = mine.empty() ? u : mine[Pick((int)mine.size())];
        Position farpos = s->getPosition() + Position(Pick(15) - 7, Pick(15) - 7, 0);
        int mode = Pick(100);
        bool hasMouse = !mine.empty() && b->getTile(farpos);
        if (hasMouse && mode < 40) o << "walk " << s->getId() << " " << farpos.x << " " << farpos.y << " " << farpos.z;
        else if (hasMouse && mode < 65 && s->getMainHandWeapon()) o << "shoot " << s->getId() << " " << (BA_SNAPSHOT + Pick(3)) << " " << farpos.x << " " << farpos.y << " " << farpos.z;
        else if (hasMouse && mode < 75 && s->getGrenadeFromBelt()) o << "throw " << s->getId() << " " << farpos.x << " " << farpos.y << " " << farpos.z;
        else if (hasMouse && mode < 80) o << "kneel " << s->getId();
        else if (hasMouse && mode < 85) o << "turn " << s->getId() << " " << farpos.x << " " << farpos.y << " " << farpos.z;
        else if (mode < 90) o << "endturn\nendturn";
        else if (!b->getTile(p)) o << "select " << u->getId();
        else if (what == 1) o << "explode " << p.x << " " << p.y << " " << p.z << " " << g << " " << u->getId() << " 0";
        else o << "placegrenade " << p.x << " " << p.y << " " << p.z << " " << g << " " << fuse << " " << u->getId();
        std::string str = o.str();
        size_t nl = str.find('\n');
        if (nl != std::string::npos) {
          script.push_back(str.substr(0, nl));
          script.push_back(str.substr(nl + 1));
        } else {
          script.push_back(str);
        }
      }
      std::string all;
      for (size_t i = 0; i < script.size(); i++) all += script[i] + "\n";
      WriteText(out + "/script.txt", all);
    } else {
      std::ifstream in(scriptArg.c_str());
      std::string line;
      while (std::getline(in, line)) script.push_back(line);
    }
    WriteNode(out + "/start.yml", b->save());
    {
      // the whole saved game of the start (with the battle): the port loads it and plays the same script
      s->save("bgamestart.sav");
      std::ifstream in((Options::getMasterUserFolder() + "bgamestart.sav").c_str(), std::ios::binary);
      std::ofstream o((out + "/start.sav").c_str(), std::ios::binary);
      o << in.rdbuf();
    }
    {
      // explode keeps the tiles it reached in a std::set<Tile*>: the order of the memory addresses of the tiles
      std::vector<std::pair<uintptr_t, int> > byAddress;
      for (int i = 0; i < b->getMapSizeXYZ(); i++) byAddress.push_back(std::make_pair((uintptr_t)b->_tiles[i], i));
      std::sort(byAddress.begin(), byAddress.end());
      std::string order;
      for (size_t i = 0; i < byAddress.size(); i++) order += (i ? "," : "") + std::to_string(byAddress[i].second);
      WriteText(out + "/start.txt", "seed=" + std::to_string((unsigned long long)RNG::getSeed()) + "\ntileorder=" + order + "\n");
    }
    g_map = bs->getMap();
    std::string done;
    for (size_t i = 0; i < script.size(); i++) ExecuteOrder(game, bs, out, g_steps++, script[i]);
    // a live script chooses every order from the state of the battle at that moment; script.txt is written after
    // every order, so that a crash of the real game leaves a script that matches the steps that were written
    for (int k = 0; k < liveCount; k++) {
      std::vector<std::string> orders = GenerateLive(b);
      for (size_t i = 0; i < orders.size(); i++) {
        ExecuteOrder(game, bs, out, g_steps, orders[i]);
        g_steps++;
        done += orders[i] + "\n";
        WriteText(out + "/script.txt", done);
      }
    }
  } catch (Exception& e) {
    fprintf(stderr, "EXCEPTION: %s\n", e.what());
    return 1;
  }
  fprintf(stderr, "ok\n");
  return 0;
}

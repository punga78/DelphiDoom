{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the automap library - the vector shapes                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Automap.Shapes;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Automap.Types,
  DelphiDoom.Automap.Shapes;

type
  [TestFixture]
  [Category('automap')]
  TTestAutomapShapes = class(TObject)
  public
    [Test]
    procedure DovrebbeDareLeStesseLineeDelVecchioAM_InitPerDoomEStrife;
    [Test]
    procedure DovrebbeDareLeStesseLineeDelVecchioAM_InitPerHereticEHexen;
    [Test]
    procedure DovrebbeContareLeLineeDellaFrecciaPerStile;
    [Test]
    procedure DovrebbeLasciareInalterataLaLineaOltreLaFine;
  end;

implementation

type
  TShapeLines = array of TAutomapLine;

const
  PLAYERRADIUS = AUTOMAP_PLAYERRADIUS;
  MAPUNIT = AUTOMAP_MAPUNIT;

// The text below is the raw one of AM_Init of IdTech1\Base\am_map.pas before the shapes became
// TAutomapShapes (commit 1e049049), compiled once for each family of games with its own {$IF}s
{$UNDEF HERETIC}
{$UNDEF HEXEN}
procedure OldShapesDoom(var APlayer_arrow, ACheat_player_arrow, ATriangle_guy, AThintriangle_guy, ATraceplayer_guy,
  AKeysquare: TShapeLines);
var
  LPl: PAutomapLine;
begin
  LPl := @APlayer_arrow[0];
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
{$ELSE}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
{$ENDIF}
  LPl.a.y := 0;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.b.x := 0;
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 8;
{$ENDIF}
  LPl.b.x := ((8 * PLAYERRADIUS) div 7);
  LPl.b.y := 0;

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7);
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
{$ELSE}
  LPl.a.x := ((8 * PLAYERRADIUS) div 7);
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 2;
{$ENDIF}
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
{$ELSE}
  LPl.a.x := ((8 * PLAYERRADIUS) div 7);
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 2;
{$ENDIF}
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
{$ELSE}
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 8;
{$ENDIF}
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 4;
{$ENDIF}

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + 3 * ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
{$ENDIF}
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;
{$ENDIF}

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + 3 * ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
{$ENDIF}
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 4;
{$ENDIF}

////////////////////////////////////////////////////////////////////////////////

  LPl := @ACheat_player_arrow[0];
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7);
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7);
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7);
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + 3 * ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + 3 * ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) div 2 + ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 2 + ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) div 2 + ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.x := 0;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := 0;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.x := 0;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 7;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 7;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 6 + ((8 * PLAYERRADIUS) div 7) div 32;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 7 - ((8 * PLAYERRADIUS) div 7) div 32;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 6 + ((8 * PLAYERRADIUS) div 7) div 32;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 7 - ((8 * PLAYERRADIUS) div 7) div 32;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 6 + ((8 * PLAYERRADIUS) div 7) div 10;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 7;

////////////////////////////////////////////////////////////////////////////////

  LPl := @ATriangle_guy[0];
  LPl.a.x := round(-0.867 * MAPUNIT);
  LPl.a.y := round(-0.5 * MAPUNIT);
  LPl.b.x := round(0.867 * MAPUNIT);
  LPl.b.y := round(-0.5 * MAPUNIT);

  inc(LPl);
  LPl.a.x := round(0.867 * MAPUNIT);
  LPl.a.y := round(-0.5 * MAPUNIT);
  LPl.b.x := 0;
  LPl.b.y := MAPUNIT;

  inc(LPl);
  LPl.a.x := 0;
  LPl.a.y := MAPUNIT;
  LPl.b.x := round(-0.867 * MAPUNIT);
  LPl.b.y := round(-0.5 * MAPUNIT);

////////////////////////////////////////////////////////////////////////////////

  LPl := @AThintriangle_guy[0];
  LPl.a.x := round(-0.5 * MAPUNIT);
  LPl.a.y := round(-0.7 * MAPUNIT);
  LPl.b.x := MAPUNIT;
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := MAPUNIT;
  LPl.a.y := 0;
  LPl.b.x := round(-0.5 * MAPUNIT);
  LPl.b.y := round(0.7 * MAPUNIT);

  inc(LPl);
  LPl.a.x := round(-0.5 * MAPUNIT);
  LPl.a.y := round(0.7 * MAPUNIT);
  LPl.b.x := round(-0.5 * MAPUNIT);
  LPl.b.y := round(-0.7 * MAPUNIT);

////////////////////////////////////////////////////////////////////////////////
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl := @AKeysquare[0];
  LPl.a.x := 0;
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);  // handle part type thing
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.x := 0;
  LPl.b.y := 0;

  inc(LPl);  // stem
  LPl.a.x := 0;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7);
  LPl.b.y := 0;

  inc(LPl);  // end lockpick part
  LPl.a.x := -((8 * PLAYERRADIUS) div 7);
  LPl.a.y :=  0;
  LPl.b.x :=  -((8 * PLAYERRADIUS) div 7);
  LPl.b.y :=  -((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);
  LPl.a.x := -3 * ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := 0;
  LPl.b.x := -3 * ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 4;

////////////////////////////////////////////////////////////////////////////////
{$ENDIF}

  LPl := @ATraceplayer_guy[0];
  LPl.a.x := 0;
  LPl.a.y := round(-0.7 * MAPUNIT);
  LPl.b.x := round(0.7 * MAPUNIT);
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := 0;
  LPl.a.y := round(0.7 * MAPUNIT);
  LPl.b.x := round(0.7 * MAPUNIT);
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := 0;
  LPl.a.y := 0;
  LPl.b.x := round(0.7 * MAPUNIT);
  LPl.b.y := 0;

////////////////////////////////////////////////////////////////////////////////
end;

{$DEFINE HERETIC}
procedure OldShapesRaven(var APlayer_arrow, ACheat_player_arrow, ATriangle_guy, AThintriangle_guy, ATraceplayer_guy,
  AKeysquare: TShapeLines);
var
  LPl: PAutomapLine;
begin
  LPl := @APlayer_arrow[0];
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
{$ELSE}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
{$ENDIF}
  LPl.a.y := 0;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.b.x := 0;
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 8;
{$ENDIF}
  LPl.b.x := ((8 * PLAYERRADIUS) div 7);
  LPl.b.y := 0;

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7);
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
{$ELSE}
  LPl.a.x := ((8 * PLAYERRADIUS) div 7);
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 2;
{$ENDIF}
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
{$ELSE}
  LPl.a.x := ((8 * PLAYERRADIUS) div 7);
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 2;
{$ENDIF}
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 4;
{$ELSE}
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 8;
{$ENDIF}
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 4;
{$ENDIF}

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + 3 * ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
{$ENDIF}
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;
{$ENDIF}

  inc(LPl);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + 3 * ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
{$ENDIF}
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 8;
{$ELSE}
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 4;
{$ENDIF}

////////////////////////////////////////////////////////////////////////////////

  LPl := @ACheat_player_arrow[0];
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7);
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7);
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7);
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) - ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + 3 * ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) + 3 * ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) + ((8 * PLAYERRADIUS) div 7) div 8;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) div 2 + ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 2 + ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) div 2 + ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.x := 0;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 6;

  inc(LPl);
  LPl.a.x := 0;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.x := 0;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 4;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 7;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 6;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 7;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 6 + ((8 * PLAYERRADIUS) div 7) div 32;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 7 - ((8 * PLAYERRADIUS) div 7) div 32;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 6 + ((8 * PLAYERRADIUS) div 7) div 32;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 7 - ((8 * PLAYERRADIUS) div 7) div 32;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 6 + ((8 * PLAYERRADIUS) div 7) div 10;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 7;

////////////////////////////////////////////////////////////////////////////////

  LPl := @ATriangle_guy[0];
  LPl.a.x := round(-0.867 * MAPUNIT);
  LPl.a.y := round(-0.5 * MAPUNIT);
  LPl.b.x := round(0.867 * MAPUNIT);
  LPl.b.y := round(-0.5 * MAPUNIT);

  inc(LPl);
  LPl.a.x := round(0.867 * MAPUNIT);
  LPl.a.y := round(-0.5 * MAPUNIT);
  LPl.b.x := 0;
  LPl.b.y := MAPUNIT;

  inc(LPl);
  LPl.a.x := 0;
  LPl.a.y := MAPUNIT;
  LPl.b.x := round(-0.867 * MAPUNIT);
  LPl.b.y := round(-0.5 * MAPUNIT);

////////////////////////////////////////////////////////////////////////////////

  LPl := @AThintriangle_guy[0];
  LPl.a.x := round(-0.5 * MAPUNIT);
  LPl.a.y := round(-0.7 * MAPUNIT);
  LPl.b.x := MAPUNIT;
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := MAPUNIT;
  LPl.a.y := 0;
  LPl.b.x := round(-0.5 * MAPUNIT);
  LPl.b.y := round(0.7 * MAPUNIT);

  inc(LPl);
  LPl.a.x := round(-0.5 * MAPUNIT);
  LPl.a.y := round(0.7 * MAPUNIT);
  LPl.b.x := round(-0.5 * MAPUNIT);
  LPl.b.y := round(-0.7 * MAPUNIT);

////////////////////////////////////////////////////////////////////////////////
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPl := @AKeysquare[0];
  LPl.a.x := 0;
  LPl.a.y := 0;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.a.y := -((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.x := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.y := ((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);  // handle part type thing
  LPl.a.x := ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := ((8 * PLAYERRADIUS) div 7) div 2;
  LPl.b.x := 0;
  LPl.b.y := 0;

  inc(LPl);  // stem
  LPl.a.x := 0;
  LPl.a.y := 0;
  LPl.b.x := -((8 * PLAYERRADIUS) div 7);
  LPl.b.y := 0;

  inc(LPl);  // end lockpick part
  LPl.a.x := -((8 * PLAYERRADIUS) div 7);
  LPl.a.y :=  0;
  LPl.b.x :=  -((8 * PLAYERRADIUS) div 7);
  LPl.b.y :=  -((8 * PLAYERRADIUS) div 7) div 2;

  inc(LPl);
  LPl.a.x := -3 * ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.a.y := 0;
  LPl.b.x := -3 * ((8 * PLAYERRADIUS) div 7) div 4;
  LPl.b.y := -((8 * PLAYERRADIUS) div 7) div 4;

////////////////////////////////////////////////////////////////////////////////
{$ENDIF}

  LPl := @ATraceplayer_guy[0];
  LPl.a.x := 0;
  LPl.a.y := round(-0.7 * MAPUNIT);
  LPl.b.x := round(0.7 * MAPUNIT);
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := 0;
  LPl.a.y := round(0.7 * MAPUNIT);
  LPl.b.x := round(0.7 * MAPUNIT);
  LPl.b.y := 0;

  inc(LPl);
  LPl.a.x := 0;
  LPl.a.y := 0;
  LPl.b.x := round(0.7 * MAPUNIT);
  LPl.b.y := 0;

////////////////////////////////////////////////////////////////////////////////
end;
{$UNDEF HERETIC}

procedure CompareLines(const AExpected, AActual: TShapeLines; const AName: string);
var
  LIndex: Integer;
begin
  Assert.AreEqual<Integer>(Length(AExpected), Length(AActual), AName + ' count');
  for LIndex := 0 to High(AExpected) do
  begin
    Assert.AreEqual<Integer>(AExpected[LIndex].A.X, AActual[LIndex].A.X, Format('%s[%d].A.X', [AName, LIndex]));
    Assert.AreEqual<Integer>(AExpected[LIndex].A.Y, AActual[LIndex].A.Y, Format('%s[%d].A.Y', [AName, LIndex]));
    Assert.AreEqual<Integer>(AExpected[LIndex].B.X, AActual[LIndex].B.X, Format('%s[%d].B.X', [AName, LIndex]));
    Assert.AreEqual<Integer>(AExpected[LIndex].B.Y, AActual[LIndex].B.Y, Format('%s[%d].B.Y', [AName, LIndex]));
  end;
end;

procedure TTestAutomapShapes.DovrebbeDareLeStesseLineeDelVecchioAM_InitPerDoomEStrife;
var
  LArrow, LCheat, LTriangle, LThin, LTrace, LKey: TShapeLines;
  LNewArrow, LNewCheat, LNewTriangle, LNewThin, LNewTrace: TShapeLines;
begin
  SetLength(LArrow, 7);
  SetLength(LCheat, 16);
  SetLength(LTriangle, 3);
  SetLength(LThin, 3);
  SetLength(LTrace, 3);
  SetLength(LKey, 8);
  OldShapesDoom(LArrow, LCheat, LTriangle, LThin, LTrace, LKey);
  SetLength(LNewArrow, 7);
  SetLength(LNewCheat, 16);
  SetLength(LNewTriangle, 3);
  SetLength(LNewThin, 3);
  SetLength(LNewTrace, 3);
  TAutomapShapes.FillPlayerArrow(@LNewArrow[0], assDoom);
  TAutomapShapes.FillCheatPlayerArrow(@LNewCheat[0]);
  TAutomapShapes.FillTriangleGuy(@LNewTriangle[0]);
  TAutomapShapes.FillThinTriangleGuy(@LNewThin[0]);
  TAutomapShapes.FillTracePlayerGuy(@LNewTrace[0]);
  CompareLines(LArrow, LNewArrow, 'player_arrow');
  CompareLines(LCheat, LNewCheat, 'cheat_player_arrow');
  CompareLines(LTriangle, LNewTriangle, 'triangle_guy');
  CompareLines(LThin, LNewThin, 'thintriangle_guy');
  CompareLines(LTrace, LNewTrace, 'traceplayer_guy');
end;

procedure TTestAutomapShapes.DovrebbeDareLeStesseLineeDelVecchioAM_InitPerHereticEHexen;
var
  LArrow, LCheat, LTriangle, LThin, LTrace, LKey: TShapeLines;
  LNewArrow, LNewCheat, LNewTriangle, LNewThin, LNewTrace, LNewKey: TShapeLines;
begin
  SetLength(LArrow, 10);
  SetLength(LCheat, 16);
  SetLength(LTriangle, 3);
  SetLength(LThin, 3);
  SetLength(LTrace, 3);
  SetLength(LKey, 8);
  OldShapesRaven(LArrow, LCheat, LTriangle, LThin, LTrace, LKey);
  SetLength(LNewArrow, 10);
  SetLength(LNewCheat, 16);
  SetLength(LNewTriangle, 3);
  SetLength(LNewThin, 3);
  SetLength(LNewTrace, 3);
  SetLength(LNewKey, 8);
  TAutomapShapes.FillPlayerArrow(@LNewArrow[0], assRaven);
  TAutomapShapes.FillCheatPlayerArrow(@LNewCheat[0]);
  TAutomapShapes.FillTriangleGuy(@LNewTriangle[0]);
  TAutomapShapes.FillThinTriangleGuy(@LNewThin[0]);
  TAutomapShapes.FillTracePlayerGuy(@LNewTrace[0]);
  TAutomapShapes.FillKeySquare(@LNewKey[0]);
  CompareLines(LArrow, LNewArrow, 'player_arrow');
  CompareLines(LCheat, LNewCheat, 'cheat_player_arrow');
  CompareLines(LTriangle, LNewTriangle, 'triangle_guy');
  CompareLines(LThin, LNewThin, 'thintriangle_guy');
  CompareLines(LTrace, LNewTrace, 'traceplayer_guy');
  CompareLines(LKey, LNewKey, 'keysquare');
end;

procedure TTestAutomapShapes.DovrebbeContareLeLineeDellaFrecciaPerStile;
begin
  Assert.AreEqual(7, TAutomapShapes.PlayerArrowLineCount(assDoom));
  Assert.AreEqual(10, TAutomapShapes.PlayerArrowLineCount(assRaven));
end;

procedure TTestAutomapShapes.DovrebbeLasciareInalterataLaLineaOltreLaFine;
var
  LLines: TShapeLines;
begin
  // the sentinel after the last line of the thin triangle must not be written
  SetLength(LLines, 4);
  LLines[3].A.X := 12345;
  TAutomapShapes.FillThinTriangleGuy(@LLines[0]);
  Assert.AreEqual<Integer>(12345, LLines[3].A.X);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestAutomapShapes);

end.
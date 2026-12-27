{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the screen of the view of the player      }
{                                                                              }
{  The two calls of renderSystem that idPlayerView makes for the quads drawn   }
{  over the view (SetColor4, DrawStretchPic in the 640 x 480 space of the      }
{  guis), with the material by name: the game has no render system.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ViewScreen.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   What idPlayerView draws over the view of the player through renderSystem (the BFG vision): the colour, then a
  ///   picture of a material in the 640 x 480 space of the guis
  /// </summary>
  ID3ViewScreen = interface
    ['{9C3B5E17-2A64-4F8D-B1E0-7D2C4A6F8E31}']
    /// <summary>renderSystem-&gt;SetColor4: the colour of the pictures that follow</summary>
    procedure SetColor4(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>renderSystem-&gt;DrawStretchPic of a rectangle with the material named <c>AMaterialName</c></summary>
    procedure DrawStretchPic(const AX, AY, AW, AH, AS1, AT1, AS2, AT2: Single; const AMaterialName: AnsiString);
  end;

implementation

end.

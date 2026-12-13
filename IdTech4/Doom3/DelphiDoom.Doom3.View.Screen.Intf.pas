{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the screen                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Screen.Intf;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Imaging.Rgba.Image, DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.Scene;

type
  /// <summary>The window of the viewer: takes the textures and the scene, gives the input, draws the frames</summary>
  ID3ViewScreen = interface
    ['{5A0E9C31-77B4-4D2A-9C1E-6B3F8A2D4E52}']
    /// <summary>Gives the image to the card and returns its handle, never 0</summary>
    function UploadTexture(const AImage: TImagingRgbaImage; const AClamp: Boolean): Integer;
    /// <summary>The geometry to draw; the textures of its batches have been uploaded</summary>
    procedure SetScene(const AScene: TD3ViewScene);
    /// <summary>Reads the messages of the window; False once it has been closed</summary>
    function Pump: Boolean;
    /// <summary>What the player asks now</summary>
    function ReadInput: TD3ViewInput;
    /// <summary>Draws a frame from the pose and shows it</summary>
    procedure Draw(const APose: TD3ViewPose);
  end;

  /// <summary>Opens a screen with the given title and client size; only the program knows the real one</summary>
  TD3ViewScreenOpener = reference to function(const ATitle: string; const AWidth, AHeight: Integer): ID3ViewScreen;

implementation

end.

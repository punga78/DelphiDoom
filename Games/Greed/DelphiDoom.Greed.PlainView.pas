{******************************************************************************}
{                                                                              }
{  Greed32: the view of the game without status bar, menus and films           }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.PlainView;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Greed.Types, DelphiDoom.Greed.Intf, DelphiDoom.Greed.Frame.Intf,
  DelphiDoom.Greed.Game.Intf, DelphiDoom.Greed.Messages.Intf, DelphiDoom.Greed.GameView.Intf,
  DelphiDoom.Greed.GameView.Types;

type
  /// <summary>
  ///   The least IGreedGameView and IGreedMessages that make a game: over the view of the level it draws only the
  ///   picture of the weapon (masked with the colour 0, scaled from the 320 x 200 view to the size of the frame);
  ///   the messages of the game are kept in a list (and written on the console if Echo is set); the menu and the
  ///   quick exit end the game; the screens between the maps, the films, the status bar and the map modes are not
  ///   drawn (the port of display.pas, menu.pas and playfli.pas takes this place)
  /// </summary>
  TGreedPlainView = class(TInterfacedObject, IGreedGameView, IGreedMessages)
  strict private
    FArchive: IGreedArchive;
    FMessages: TStringList;
    FEcho: Boolean;
    FPictureLump: Integer;
    FPicture: TGreedImage;
    procedure LoadPicture(ALump: Integer);
  public
    /// <summary>EArgumentNilException if AArchive is nil</summary>
    constructor Create(const AArchive: IGreedArchive);
    destructor Destroy; override;
    // IGreedGameView
    /// <summary>Refreshes the ammo display.</summary>
    procedure RefreshAmmo;
    /// <summary>Refreshes the goal item display.</summary>
    procedure RefreshGoalItem;
    /// <summary>Resets the display.</summary>
    procedure ResetDisplay;
    /// <summary>Clears the messages.</summary>
    procedure ResetMessages;
    /// <summary>Sets the total duration of the current effect in tics.</summary>
    procedure SetTotalEffectTime(ATics: Integer);
    /// <summary>Shows the mission briefing of a map.</summary>
    procedure MissionBriefing(AMap: Integer);
    /// <summary>Shows the end game sequence of an episode.</summary>
    procedure EndGame(AEpisode: Integer);
    /// <summary>Plays an FLI movie.</summary>
    procedure PlayFli(AMovie: Integer);
    /// <summary>Starts the wait screen.</summary>
    procedure StartWait;
    /// <summary>Updates the wait screen.</summary>
    procedure UpdateWait;
    /// <summary>Ends the wait screen.</summary>
    procedure EndWait;
    /// <summary>Fades out the level view.</summary>
    procedure FadeOutLevel;
    /// <summary>Changes the view size.</summary>
    /// <param name="ABigger">True to enlarge the view, False to reduce it.</param>
    procedure ChangeViewSize(ABigger: Boolean);
    /// <summary>Sets the current episode.</summary>
    procedure SetGameEpisode(AEpisode: Integer);
    /// <summary>Shows the menu.</summary>
    function ShowMenu: Boolean;
    /// <summary>Shows the help screen.</summary>
    procedure ShowHelp;
    /// <summary>Shows the pause screen.</summary>
    procedure ShowPause;
    /// <summary>Asks the player to confirm quitting.</summary>
    function ConfirmQuit: Boolean;
    /// <summary>Draws an overlay on a frame.</summary>
    procedure DrawOverlay(var AFrame: TGreedFrame; const AOverlay: TGreedViewOverlay);
    // IGreedMessages
    /// <summary>Writes a message for the player.</summary>
    procedure WriteMessage(const AText: string);
    /// <summary>Every message of the game, in order</summary>
    property Messages: TStringList read FMessages;
    /// <summary>The messages are also written on the console</summary>
    property Echo: Boolean read FEcho write FEcho;
  end;

implementation

uses
  DelphiDoom.Greed.PictureDecoder, DelphiDoom.Greed.Game;

{ TGreedPlainView }

constructor TGreedPlainView.Create(const AArchive: IGreedArchive);
begin
  inherited Create;
  if not Assigned(AArchive) then
    raise EArgumentNilException.Create('AArchive');
  FArchive := AArchive;
  FMessages := TStringList.Create;
  FPictureLump := -1;
end;

destructor TGreedPlainView.Destroy;
begin
  FMessages.Free;
  inherited Destroy;
end;

procedure TGreedPlainView.RefreshAmmo;
begin
end;

procedure TGreedPlainView.RefreshGoalItem;
begin
end;

procedure TGreedPlainView.ResetDisplay;
begin
end;

procedure TGreedPlainView.ResetMessages;
begin
end;

procedure TGreedPlainView.SetTotalEffectTime(ATics: Integer);
begin
end;

procedure TGreedPlainView.MissionBriefing(AMap: Integer);
begin
end;

procedure TGreedPlainView.EndGame(AEpisode: Integer);
begin
  WriteMessage(Format('End of the episode %d', [AEpisode]));
end;

procedure TGreedPlainView.PlayFli(AMovie: Integer);
begin
  WriteMessage(Format('Film %d', [AMovie]));
end;

procedure TGreedPlainView.StartWait;
begin
end;

procedure TGreedPlainView.UpdateWait;
begin
end;

procedure TGreedPlainView.EndWait;
begin
end;

procedure TGreedPlainView.FadeOutLevel;
begin
end;

procedure TGreedPlainView.ChangeViewSize(ABigger: Boolean);
begin
end;

procedure TGreedPlainView.SetGameEpisode(AEpisode: Integer);
begin
end;

function TGreedPlainView.ShowMenu: Boolean;
begin
  // there is no menu: Escape leaves the game
  Result := True;
end;

procedure TGreedPlainView.ShowHelp;
begin
end;

procedure TGreedPlainView.ShowPause;
begin
end;

function TGreedPlainView.ConfirmQuit: Boolean;
begin
  Result := True;
end;

procedure TGreedPlainView.LoadPicture(ALump: Integer);
var
  LDecoder: IGreedImageDecoder;
begin
  FPictureLump := ALump;
  FPicture := Default(TGreedImage);
  if (ALump < 0) or (ALump >= FArchive.LumpCount) then
    Exit;
  LDecoder := TGreedPictureDecoder.Create;
  try
    FPicture := LDecoder.Decode(FArchive.ReadLump(ALump));
  except
    // a lump that is not a picture draws nothing
    on EGreedDataException do
      FPicture := Default(TGreedImage);
  end;
end;

procedure TGreedPlainView.DrawOverlay(var AFrame: TGreedFrame; const AOverlay: TGreedViewOverlay);
var
  LX, LY, LSourceX, LSourceY: Integer;
  LPixel: Byte;
begin
  if (not AOverlay.WeaponVisible) or (AOverlay.WeaponLump < 0) then
    Exit;
  if AOverlay.WeaponLump <> FPictureLump then
    LoadPicture(AOverlay.WeaponLump);
  if (FPicture.Width = 0) or (AFrame.Width < 1) or (AFrame.Height < 1) then
    Exit;
  // the weapon is placed in the 320 x 200 view: the frame can be larger
  for LY := 0 to AFrame.Height - 1 do
  begin
    LSourceY := LY * GREED_GAME_VIEW_HEIGHT div AFrame.Height - AOverlay.WeaponY;
    if (LSourceY < 0) or (LSourceY >= FPicture.Height) then
      Continue;
    for LX := 0 to AFrame.Width - 1 do
    begin
      LSourceX := LX * GREED_GAME_VIEW_WIDTH div AFrame.Width - AOverlay.WeaponX;
      if (LSourceX < 0) or (LSourceX >= FPicture.Width) then
        Continue;
      LPixel := FPicture.Pixels[LSourceY * FPicture.Width + LSourceX];
      if LPixel <> 0 then
        AFrame.Pixels[LY * AFrame.Width + LX] := LPixel;
    end;
  end;
end;

procedure TGreedPlainView.WriteMessage(const AText: string);
begin
  FMessages.Add(AText);
  if FEcho then
    Writeln(AText);
end;

end.

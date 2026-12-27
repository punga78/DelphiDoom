{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a fake audio of the map that counts  }
{  what the selection asks                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.CountingAudio;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.MapUi.Intf;

type
  /// <summary>Counts what the selection asks of the audio</summary>
  TCountingAudio = class(TInterfacedObject, IWarMapAudio)
  public
    Dudes: Integer;
    Buildings: Integer;
    Clicks: Integer;
    /// <summary>Counts only the click sound of the interface.</summary>
    procedure PlaySound(AAudioId: Integer);
    /// <summary>Does nothing.</summary>
    procedure PlayRandomSound(AFromId, AToId: Integer);
    /// <summary>Does nothing.</summary>
    procedure Acknowledge(APlayer: Integer);
    /// <summary>Counts the selection of a unit.</summary>
    procedure DudeSelected(ASlot: Integer);
    /// <summary>Counts the selection of a building.</summary>
    procedure BuildingSelected(ASlot: Integer);
  end;

implementation

uses
  DelphiDoom.War.Sound.Ids;

{ TCountingAudio }

procedure TCountingAudio.PlaySound(AAudioId: Integer);
begin
  if AAudioId = WAR_SND_UI_CLICK then
    Inc(Clicks);
end;

procedure TCountingAudio.PlayRandomSound(AFromId, AToId: Integer);
begin
end;

procedure TCountingAudio.Acknowledge(APlayer: Integer);
begin
end;

procedure TCountingAudio.DudeSelected(ASlot: Integer);
begin
  Inc(Dudes);
end;

procedure TCountingAudio.BuildingSelected(ASlot: Integer);
begin
  Inc(Buildings);
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the heads of the actors     }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.HeadStats;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.DamageStats, DelphiDoom.D3Game.HeadStats.Intf;

type
  /// <summary>
  ///   The counts of the damage with those of the heads: the game holds it as ID3DamageStats and a part finds the
  ///   counts of the heads with Supports
  /// </summary>
  TD3HeadStats = class(TD3DamageStats, ID3HeadStats)
  strict private
    FHeads: Integer;
    FPresented: Integer;
    FLinked: Integer;
    FAttachmentDamages: Integer;
  public
    /// <inheritdoc/>
    procedure NoteFrame(const AHeads, APresented, ALinked: Integer);
    /// <inheritdoc/>
    procedure NoteAttachmentDamage;
    /// <inheritdoc/>
    function GetHeads: Integer;
    /// <inheritdoc/>
    function GetPresented: Integer;
    /// <inheritdoc/>
    function GetLinked: Integer;
    /// <inheritdoc/>
    function GetAttachmentDamages: Integer;
  end;

implementation

procedure TD3HeadStats.NoteFrame(const AHeads, APresented, ALinked: Integer);
begin
  FHeads := AHeads;
  FPresented := APresented;
  FLinked := ALinked;
end;

procedure TD3HeadStats.NoteAttachmentDamage;
begin
  Inc(FAttachmentDamages);
end;

function TD3HeadStats.GetHeads: Integer;
begin
  Result := FHeads;
end;

function TD3HeadStats.GetPresented: Integer;
begin
  Result := FPresented;
end;

function TD3HeadStats.GetLinked: Integer;
begin
  Result := FLinked;
end;

function TD3HeadStats.GetAttachmentDamages: Integer;
begin
  Result := FAttachmentDamages;
end;

end.

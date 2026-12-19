{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - an alien race (AlienRace) Derived from   }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.AlienRace;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.NodeReader;

type
  /// <summary>Represents an alien race: the ranks of its members, from the weakest to the strongest</summary>
  TXcomAlienRace = class
  strict private
    FId: string;
    FMembers: TArray<string>;
  public
    /// <summary>Creates a new alien race instance.</summary>
    constructor Create(const AId: string);
    /// <summary>Loads the alien race values from the given YAML node.</summary>
    procedure Load(const ANode: IYamlNode);
    /// <summary>Gets the id.</summary>
    property Id: string read FId;
    /// <summary>Gets the members.</summary>
    property Members: TArray<string> read FMembers;
    /// <summary>getMember: the member of a rank; an index outside the list is EXcomModException (undefined in the C++)</summary>
    function GetMember(AIndex: Integer): string;
  end;

implementation

const
  SRaceMemberNotFound = 'Xcom: the race %s has no member %d';

{ TXcomAlienRace }

constructor TXcomAlienRace.Create(const AId: string);
begin
  inherited Create;
  FId := AId;
end;

procedure TXcomAlienRace.Load(const ANode: IYamlNode);
begin
  FId := TXcomNodeReader.ReadString(ANode, 'id', FId);
  FMembers := TXcomNodeReader.ReadStrings(ANode, 'members', FMembers);
end;

function TXcomAlienRace.GetMember(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= Length(FMembers)) then
    raise EXcomModException.CreateFmt(SRaceMemberNotFound, [FId, AIndex]);
  Result := FMembers[AIndex];
end;

end.

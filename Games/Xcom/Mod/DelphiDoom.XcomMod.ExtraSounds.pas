{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - extra sounds of a sound set              }
{  (ExtraSounds) Derived from OpenXcom (the OpenXcom Developers), available    }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version; see Games\Xcom\Formats\README.md for the license of this     }
{  unit                                                                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.ExtraSounds;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomMod.IntStringMap;

type
  /// <summary>The sound files that a mod adds to a sound set, by number (ExtraSounds)</summary>
  TXcomExtraSounds = class
  strict private
    FType: string;
    FSounds: TXcomIntStringMap;
    FMod: TXcomModData;
  public
    /// <summary>Creates a new extra sounds instance.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <param name="ACurrent">The mod that the sounds belong to (_current)</param>
    /// <summary>Loads the type and the sound files from the given YAML node and records the mod that defines them.</summary>
    procedure Load(const ANode: IYamlNode; const ACurrent: TXcomModData);
    /// <summary>Gets the set name.</summary>
    property SetName: string read FType;
    /// <summary>Gets the sounds.</summary>
    property Sounds: TXcomIntStringMap read FSounds;
    /// <summary>Gets the mod data.</summary>
    property ModData: TXcomModData read FMod;
  end;

implementation

{ TXcomExtraSounds }

constructor TXcomExtraSounds.Create;
begin
  inherited Create;
  FSounds := TXcomIntStringMap.Create;
end;

destructor TXcomExtraSounds.Destroy;
begin
  FSounds.Free;
  inherited Destroy;
end;

procedure TXcomExtraSounds.Load(const ANode: IYamlNode; const ACurrent: TXcomModData);
begin
  FType := TXcomNodeReader.ReadString(ANode, 'type', FType);
  FSounds.ReadField(ANode, 'files');
  FMod := ACurrent;
end;

end.

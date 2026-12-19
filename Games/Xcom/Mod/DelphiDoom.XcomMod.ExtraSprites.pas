{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - extra sprites of a surface set           }
{  (ExtraSprites) Derived from OpenXcom (the OpenXcom Developers), available   }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version; see Games\Xcom\Formats\README.md for the license of this     }
{  unit                                                                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.ExtraSprites;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomMod.IntStringMap;

type
  /// <summary>The image files that a mod adds to a surface set, by number (ExtraSprites)</summary>
  TXcomExtraSprites = class
  strict private
    FType: string;
    FSprites: TXcomIntStringMap;
    FWidth: Integer;
    FHeight: Integer;
    FSingleImage: Boolean;
    FSubX: Integer;
    FSubY: Integer;
    FMod: TXcomModData;
  public
    /// <summary>Creates a new extra sprites instance.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <param name="ACurrent">The mod that the sprites belong to (_current)</param>
    /// <summary>Loads the type and the sprite definitions from the given YAML node and records the mod that defines them.</summary>
    procedure Load(const ANode: IYamlNode; const ACurrent: TXcomModData);
    /// <summary>Gets the set name.</summary>
    property SetName: string read FType;
    /// <summary>Gets the sprites.</summary>
    property Sprites: TXcomIntStringMap read FSprites;
    /// <summary>Gets the width.</summary>
    property Width: Integer read FWidth;
    /// <summary>Gets the height.</summary>
    property Height: Integer read FHeight;
    /// <summary>Gets the single image flag.</summary>
    property SingleImage: Boolean read FSingleImage;
    /// <summary>Gets the sub x.</summary>
    property SubX: Integer read FSubX;
    /// <summary>Gets the sub y.</summary>
    property SubY: Integer read FSubY;
    /// <summary>Gets the mod data.</summary>
    property ModData: TXcomModData read FMod;
  end;

implementation

{ TXcomExtraSprites }

constructor TXcomExtraSprites.Create;
begin
  inherited Create;
  FSprites := TXcomIntStringMap.Create;
  FWidth := 320;
  FHeight := 200;
end;

destructor TXcomExtraSprites.Destroy;
begin
  FSprites.Free;
  inherited Destroy;
end;

procedure TXcomExtraSprites.Load(const ANode: IYamlNode; const ACurrent: TXcomModData);
begin
  FType := TXcomNodeReader.ReadString(ANode, 'type', FType);
  FSprites.ReadField(ANode, 'files');
  FWidth := TXcomNodeReader.ReadInteger(ANode, 'width', FWidth);
  FHeight := TXcomNodeReader.ReadInteger(ANode, 'height', FHeight);
  FSingleImage := TXcomNodeReader.ReadBoolean(ANode, 'singleImage', FSingleImage);
  FSubX := TXcomNodeReader.ReadInteger(ANode, 'subX', FSubX);
  FSubY := TXcomNodeReader.ReadInteger(ANode, 'subY', FSubY);
  FMod := ACurrent;
end;

end.

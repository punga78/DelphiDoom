{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - extra strings of a language              }
{  (ExtraStrings) Derived from OpenXcom (the OpenXcom Developers), available   }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version; see Games\Xcom\Formats\README.md for the license of this     }
{  unit                                                                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.ExtraStrings;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.NodeReader;

type
  /// <summary>The strings that a mod adds to a language (ExtraStrings)</summary>
  TXcomExtraStrings = class
  strict private
    FStrings: TXcomStringMap<string>;
  public
    /// <summary>Creates a new extra strings instance.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   Loads "strings": a scalar is a string; a map is a string with plural forms, one per key named
    ///   "id_key"; anything else is ignored
    /// </summary>
    procedure Load(const ANode: IYamlNode);
    /// <summary>Gets the strings.</summary>
    property Strings: TXcomStringMap<string> read FStrings;
  end;

implementation

uses
  DelphiDoom.Yaml.Types;

{ TXcomExtraStrings }

constructor TXcomExtraStrings.Create;
begin
  inherited Create;
  FStrings := TXcomStringMap<string>.Create;
end;

destructor TXcomExtraStrings.Destroy;
begin
  FStrings.Free;
  inherited Destroy;
end;

procedure TXcomExtraStrings.Load(const ANode: IYamlNode);
var
  LPair, LForm: TYamlPair;
begin
  for LPair in TXcomNodeReader.Field(ANode, 'strings').Pairs do
  begin
    if LPair.Value.IsScalar then
      FStrings.SetValue(TXcomNodeReader.TextOf(LPair.Key), TXcomNodeReader.TextOf(LPair.Value))
    else if LPair.Value.IsMap then
      for LForm in LPair.Value.Pairs do
        FStrings.SetValue(TXcomNodeReader.TextOf(LPair.Key) + '_' + TXcomNodeReader.TextOf(LForm.Key),
          TXcomNodeReader.TextOf(LForm.Value));
  end;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom menu library - battle.cfg on disk Derived from OpenXcom    }
{  (the OpenXcom Developers), available under the GNU General Public License,  }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMenu.DiskNewBattleStore;

{$I DelphiDoom.XcomMenu.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMenu.NewBattle.Intf, DelphiDoom.XcomMenu.NewBattleStore.Intf;

type
  /// <summary>
  ///   IXcomNewBattleStore on a file (NewBattleState::load and save with their "battle" name): a file that is not
  ///   there or is not YAML gives nil, a folder that cannot be written is ignored as the C++ does (it only logs)
  /// </summary>
  TXcomDiskNewBattleStore = class(TInterfacedObject, IXcomNewBattleStore)
  strict private
    FFileName: string;
  public
    /// <param name="AFolder">Options::getMasterUserFolder</param>
    /// <summary>Creates the store that keeps the new battle settings in the given folder.</summary>
    constructor Create(const AFolder: string);
    /// <summary>Loads the saved new battle settings.</summary>
    function Load: IYamlNode;
    /// <summary>Saves the new battle settings.</summary>
    procedure Save(const ADocument: IYamlNode);
  end;

const
  XCOM_NEW_BATTLE_FILE = 'battle.cfg';

implementation

uses
  System.Classes, System.IOUtils, DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Factory;

constructor TXcomDiskNewBattleStore.Create(const AFolder: string);
begin
  inherited Create;
  FFileName := TPath.Combine(AFolder, XCOM_NEW_BATTLE_FILE);
end;

function TXcomDiskNewBattleStore.Load: IYamlNode;
begin
  Result := nil;
  if not TFile.Exists(FFileName) then
    Exit;
  try
    Result := TYamlFactory.CreateParser.Load(TFile.ReadAllBytes(FFileName));
  except
    // YAML::Exception: the screen starts from the defaults
    on EYamlException do
      Result := nil;
  end;
end;

procedure TXcomDiskNewBattleStore.Save(const ADocument: IYamlNode);
begin
  try
    TDirectory.CreateDirectory(ExtractFilePath(FFileName));
    TFile.WriteAllBytes(FFileName, BytesOf(TYamlFactory.Dump(ADocument)));
  except
    // "Failed to save battle.cfg": the battle goes on without the file
    on EInOutError do
      ;
    on EFOpenError do
      ;
    on EFCreateError do
      ;
  end;
end;

end.

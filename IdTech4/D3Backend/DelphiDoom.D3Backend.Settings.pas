{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the backend                       }
{                                                                              }
{  ID3BackendSettings with the defaults of RenderSystem_init.cpp, changed by   }
{  the console or by the tests. Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Settings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Settings.Intf;

type
  /// <summary>The cvars of the backend as fields; they start at the defaults of the original ("1" and "1")</summary>
  TD3BackendSettings = class(TInterfacedObject, ID3BackendSettings)
  strict private
    FUseStateCaching: Boolean;
    FUseScissor: Boolean;
  public
    /// <summary>r_useStateCaching and r_useScissor on</summary>
    constructor Create;
    /// <summary>r_useStateCaching</summary>
    function UseStateCaching: Boolean;
    /// <summary>r_useScissor</summary>
    function UseScissor: Boolean;
    /// <summary>Sets r_useStateCaching</summary>
    procedure SetUseStateCaching(const AValue: Boolean);
    /// <summary>Sets r_useScissor</summary>
    procedure SetUseScissor(const AValue: Boolean);
  end;

implementation

{ TD3BackendSettings }

constructor TD3BackendSettings.Create;
begin
  inherited Create;
  FUseStateCaching := True;
  FUseScissor := True;
end;

function TD3BackendSettings.UseStateCaching: Boolean;
begin
  Result := FUseStateCaching;
end;

function TD3BackendSettings.UseScissor: Boolean;
begin
  Result := FUseScissor;
end;

procedure TD3BackendSettings.SetUseStateCaching(const AValue: Boolean);
begin
  FUseStateCaching := AValue;
end;

procedure TD3BackendSettings.SetUseScissor(const AValue: Boolean);
begin
  FUseScissor := AValue;
end;

end.

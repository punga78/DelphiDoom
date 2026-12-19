{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the interactions of slice 5       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeInteractionDrawer;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.InteractionDrawer.Intf;

type
  /// <summary>
  ///   The number of the surfaces of a list of a light of the view (the interactions are not in the view yet)
  /// </summary>
  TTestD3BackendInteractionCount = reference to function(const ALightIndex: Integer;
    const AList: TD3DrawPassList): Integer;

  /// <summary>
  ///   ID3BackendInteractionDrawer for the tests: every call writes the PASS line that the stub of
  ///   harness_stencilshadow.cpp writes (the light, the list if it has surfaces, their number, backEnd.depthFunc)
  /// </summary>
  TTestD3BackendInteractionDrawer = class(TInterfacedObject, ID3BackendInteractionDrawer)
  strict private
    FLines: TStrings;
    FViewState: TD3BackendViewState;
    FCount: TTestD3BackendInteractionCount;
    FCalls: Integer;
  public
    /// <summary>The lines and the view state are not owned</summary>
    constructor Create(const ALines: TStrings; const AViewState: TD3BackendViewState;
      const ACount: TTestD3BackendInteractionCount);
    /// <summary>PASS RB_ARB2_CreateDrawInteractions light=N list=L count=C depthFunc=X</summary>
    procedure CreateDrawInteractions(const AView: TD3BackendView; const ALightIndex: Integer;
      const AList: TD3DrawPassList);
    /// <summary>The calls received</summary>
    property Calls: Integer read FCalls;
  end;

implementation

{ TTestD3BackendInteractionDrawer }

constructor TTestD3BackendInteractionDrawer.Create(const ALines: TStrings; const AViewState: TD3BackendViewState;
  const ACount: TTestD3BackendInteractionCount);
begin
  inherited Create;
  FLines := ALines;
  FViewState := AViewState;
  FCount := ACount;
end;

procedure TTestD3BackendInteractionDrawer.CreateDrawInteractions(const AView: TD3BackendView;
  const ALightIndex: Integer; const AList: TD3DrawPassList);
var
  LCount: Integer;
  LName: string;
begin
  Inc(FCalls);
  LCount := FCount(ALightIndex, AList);
  // the stub of the driver can only name a list that has surfaces (a NULL chain is the same for all)
  if LCount = 0 then
    LName := '-'
  else
    case AList of
      TD3DrawPassList.LocalInteractions:
        LName := 'local';
      TD3DrawPassList.GlobalInteractions:
        LName := 'global';
      TD3DrawPassList.TranslucentInteractions:
        LName := 'translucent';
    else
      LName := '?';
    end;
  FLines.Add(Format('PASS RB_ARB2_CreateDrawInteractions light=%d list=%s count=%d depthFunc=%.8X',
    [ALightIndex, LName, LCount, FViewState.DepthFunc]));
end;

end.

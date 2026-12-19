{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the interactions of a list of a light          }
{                                                                              }
{  RB_ARB2_CreateDrawInteractions as a contract: slice 5 of                    }
{  docs\DOOM3_BACKEND_ARB2.md draws the interactions, the light loop of slice  }
{  3 calls it where the original does. Written for the repository.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.InteractionDrawer.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   RB_ARB2_CreateDrawInteractions of a list of a light of the view. Called for every list of every light the loop
  ///   draws, even an empty one, as the original calls it with a NULL chain; the depth function of the light passes
  ///   is in the state of the view (GLS_DEPTHFUNC_LESS for the translucent ones)
  /// </summary>
  ID3BackendInteractionDrawer = interface
    ['{3D61F0A8-92B7-4C5E-A4D3-8B07E1C95F26}']
    /// <summary>
    ///   The interactions of the list AList (LocalInteractions, GlobalInteractions or TranslucentInteractions) of
    ///   AView.Lights[ALightIndex]
    /// </summary>
    procedure CreateDrawInteractions(const AView: TD3BackendView; const ALightIndex: Integer;
      const AList: TD3DrawPassList);
  end;

implementation

end.

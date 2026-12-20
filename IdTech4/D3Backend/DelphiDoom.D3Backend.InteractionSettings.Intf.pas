{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the interactions                  }
{                                                                              }
{  The cvars that RB_ARB2_CreateDrawInteractions, RB_ARB2_DrawInteraction,     }
{  RB_CreateSingleDrawInteractions and RB_SubmittInteraction read (slice 5 of  }
{  docs\DOOM3_BACKEND_ARB2.md). Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.InteractionSettings.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>The cvars of the interactions, read at every call as the idCVar of the original</summary>
  ID3InteractionSettings = interface
    ['{E4B27A90-6D15-4C3F-8A2E-9F05C17D3B64}']
    /// <summary>r_skipInteractions (default false): no lit surface is drawn (its vertex pointers are set)</summary>
    function SkipInteractions: Boolean;
    /// <summary>r_skipDiffuse (default false): the diffuse image is _black</summary>
    function SkipDiffuse: Boolean;
    /// <summary>r_skipSpecular (default false): the specular image is _black</summary>
    function SkipSpecular: Boolean;
    /// <summary>r_skipBump (default false): the bump image is _flat</summary>
    function SkipBump: Boolean;
    /// <summary>
    ///   r_testARBProgram (default false): the test programs, the 2D specular table and the local origins in the
    ///   fragment program
    /// </summary>
    function TestArbProgram: Boolean;
  end;

implementation

end.

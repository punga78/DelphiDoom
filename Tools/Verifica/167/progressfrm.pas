{******************************************************************************}
{                                                                              }
{  DelphiDoom: progressfrm                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit progressfrm;

// stub of the progress window of DD_VOXEL for the harness

interface

procedure ProgressStart(const s: string; const total: integer);
procedure ProgressStep;
procedure ProgressStop;

implementation

procedure ProgressStart(const s: string; const total: integer);
begin
end;

procedure ProgressStep;
begin
end;

procedure ProgressStop;
begin
end;

end.

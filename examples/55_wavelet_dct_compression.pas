program WaveletDCTCompression;

{$mode objfpc}{$H+}{$J-}

uses
  Math, MathBase.SharedTypes, EngineeringLib.DSP;

const
  N = 1024;
  Kept = 64;

{ Select by magnitude across all bands, including the approximation.
  Strict comparison and ascending scans give ties to the lower index. }
procedure Threshold(var C: TDoubleArray);
var
  Keep: array[0..N - 1] of Boolean;
  I, J, Best: Integer;
begin
  FillChar(Keep, SizeOf(Keep), 0);
  for J := 1 to Kept do
  begin
    Best := -1;
    for I := 0 to High(C) do
      if not Keep[I] and ((Best < 0) or (Abs(C[I]) > Abs(C[Best]))) then
        Best := I;
    Keep[Best] := True;
  end;
  for I := 0 to High(C) do
    if not Keep[I] then C[I] := 0;
end;

function RelativeError(const X, Y: TDoubleArray): Double;
var
  I: Integer;
  Error, Energy: Double;
begin
  Error := 0;
  Energy := 0;
  for I := 0 to High(X) do
  begin
    Error := Error + Sqr(X[I] - Y[I]);
    Energy := Energy + Sqr(X[I]);
  end;
  Result := Sqrt(Error / Energy);
end;

procedure Compare(const Name: string; const X: TDoubleArray);
var
  Family: TWaveletFamily;
  Depth: Integer;
  Wavelet: TWaveletPlan;
  DCT: TDCTPlan;
  C: TDoubleArray;
begin
  Write(Name);
  for Family := wfHaar to wfDb8 do
  begin
    if Family = wfHaar then Depth := TWaveletPlan.MaximumLevels(N)
    else Depth := 6;
    Wavelet := TWaveletPlan.Create(N, Family, Depth);
    try
      C := Wavelet.Analyze(X);
      Threshold(C);
      Wavelet.SynthesizeInto(C, C);
      Write(' | ', RelativeError(X, C):0:6);
    finally
      Wavelet.Free;
    end;
  end;
  DCT := TDCTPlan.Create(N);
  try
    C := DCT.Execute(X, dkII);
    Threshold(C);
    DCT.ExecuteInto(C, C, dkIII);
    WriteLn(' | ', RelativeError(X, C):0:6);
  finally
    DCT.Free;
  end;
end;

var
  Doppler, HeaviSine: TDoubleArray;
  I: Integer;
  T: Double;
begin
  SetLength(Doppler, N);
  SetLength(HeaviSine, N);
  for I := 0 to N - 1 do
  begin
    T := I / N;
    Doppler[I] := Sqrt(T * (1 - T)) * Sin(2.1 * Pi / (T + 0.05));
    HeaviSine[I] := 4 * Sin(4 * Pi * T) - Sign(T - 0.3) - Sign(0.72 - T);
  end;
  WriteLn('Relative L2 reconstruction error after keeping ', Kept, ' of ', N, ' coefficients');
  WriteLn('Signal | Haar (full) | Db2 (6) | Db4 (6) | Db8 (6) | DCT-II (orthonormal)');
  Compare('Doppler', Doppler);
  Compare('HeaviSine', HeaviSine);
  WriteLn('wavelet and DCT compression: success');
end.

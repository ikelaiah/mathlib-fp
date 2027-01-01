{$push}
{$asmmode intel}
{ Shared by the library and the benchmark. All registers are volatile on Win64 and SysV except
  RBX, saved across CPUID. Never execute XGETBV without OSXSAVE. }
function BasicLeaf: LongWord; assembler; nostackframe;
asm
  mov r8, rbx
  xor eax, eax
  cpuid
  mov rbx, r8
end;

function StateFeatures: LongWord; assembler; nostackframe;
asm
  mov r8, rbx
  mov eax, 1
  cpuid
  mov eax, ecx
  mov rbx, r8
end;

function ExtendedFeatures: LongWord; assembler; nostackframe;
asm
  mov r8, rbx
  mov eax, 7
  xor ecx, ecx
  cpuid
  mov eax, ebx
  mov rbx, r8
end;

function EnabledState: LongWord; assembler; nostackframe;
asm
  xor ecx, ecx
  xgetbv
end;

const
  RequiredState = $1c000000;  { XSAVE, OSXSAVE and AVX }

function SupportsQuad(MaxLeaf, State, Features, XCR0: LongWord): Boolean;
begin
  Result := (MaxLeaf >= 7) and (State and RequiredState = RequiredState)
    and (Features and $20 <> 0) and (XCR0 and 6 = 6);
end;

function DetectQuad: Boolean;
var
  MaxLeaf, State: LongWord;
begin
  MaxLeaf := BasicLeaf;
  if MaxLeaf < 7 then Exit(False);
  State := StateFeatures;
  if State and RequiredState <> RequiredState then Exit(False);
  Result := SupportsQuad(MaxLeaf, State, ExtendedFeatures, EnabledState);
end;

{ Same record and summation order as VectorPair. VPSLLQ/VPSRLQ
  on 256-bit integer lanes require AVX2. Count must be positive. }
procedure VectorQuad(var P: TPair); assembler; nostackframe;
asm
  {$ifdef windows}
  mov r10, rcx
  {$else}
  mov r10, rdi
  {$endif}
  mov rax, [r10]
  mov rdx, [r10+8]
  mov r8, [r10+24]
  mov r9, [r10+32]
  vxorpd ymm0, ymm0, ymm0
  vxorpd ymm1, ymm1, ymm1
@next:
  vbroadcastsd ymm2, [rax]
  vmulpd ymm2, ymm2, [rdx]
  vaddpd ymm5, ymm0, ymm2

  { Select the larger magnitude separately in each of the four lanes. }
  vpsllq ymm3, ymm0, 1
  vpsrlq ymm3, ymm3, 1
  vpsllq ymm4, ymm2, 1
  vpsrlq ymm4, ymm4, 1
  vcmppd ymm3, ymm3, ymm4, 1
  vxorpd ymm4, ymm2, ymm0
  vandpd ymm4, ymm4, ymm3
  vxorpd ymm0, ymm0, ymm4
  vxorpd ymm2, ymm2, ymm4
  vsubpd ymm0, ymm0, ymm5
  vaddpd ymm0, ymm0, ymm2
  vaddpd ymm1, ymm1, ymm0
  vmovapd ymm0, ymm5
  add rax, 8
  add rdx, r8
  dec r9
  jnz @next
  vaddpd ymm0, ymm0, ymm1
  mov rax, [r10+16]
  vmovupd [rax], ymm0
  vzeroupper
end;
{$pop}

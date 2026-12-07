# splice.py BASE DONOR OUT NAME : copy BASE gguf but take tensor NAME (data + type) from DONOR.
import sys; sys.path.insert(0,"/home/headchef/qgguf/llama.cpp/gguf-py")
import gguf
base,donor,out,name=sys.argv[1:5]
rb=gguf.GGUFReader(base); rd=gguf.GGUFReader(donor)
dt={t.name:t for t in rd.tensors}[name]
arch=rb.fields["general.architecture"].contents()
w=gguf.GGUFWriter(out, arch=arch, endianess=rb.endianess)
al=rb.fields.get("general.alignment")
if al: w.data_alignment=al.contents()
for f in rb.fields.values():
    if f.name=="general.architecture" or f.name.startswith("GGUF."): continue
    vt=f.types[0]; st=f.types[-1] if vt==gguf.GGUFValueType.ARRAY else None
    w.add_key_value(f.name, f.contents(), vt, sub_type=st)
ts=[dt if t.name==name else t for t in rb.tensors]
for t in ts: w.add_tensor_info(t.name, t.data.shape, t.data.dtype, t.data.nbytes, t.tensor_type)
w.write_header_to_file(); w.write_kv_data_to_file(); w.write_ti_data_to_file()
for t in ts: w.write_tensor_data(t.data, tensor_endianess=rb.endianess)
w.close(); print("ok", name, dt.tensor_type.name)

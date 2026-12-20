# prints a tag before every return of the functions of the certificate of
# GRBMILPSolver, and the outcome of move_basis() and of GRBBSolve()
import re, sys
p = sys.argv[1]
src = open(p).read().split("\n")
out, fun = [], None
for k, l in enumerate(src, 1):
    m = re.match(r"^\S.*GRBMILPSolver::(keep_basis|logical_sign|certify_bounds)\(", l)
    if m:
        fun = m.group(1)
    elif re.match(r"^ \}  // end\(", l):
        fun = None
    if fun and re.match(r"^\s*return\b", l) and l.rstrip().endswith(";"):
        ind = re.match(r"^\s*", l).group(0)
        out.append(ind + '{ std::cerr << "CERTDBG ' + fun + ' L' + str(k) +
                   '" << std::endl; ' + l.strip() + " }")
        continue
    out.append(l)
    if fun == "certify_bounds" and "const int res = move_basis(" in l:
        pass
    if fun and "ptol , dtol , column , solve , value );" in l:
        out.append(' std::cerr << "CERTDBG move_basis " << res << " value " << value << std::endl;')
    if fun and re.match(r"^\s*if\( GRBBSolve\(", l):
        pass
text = "\n".join(out)
text = text.replace('if( GRBBSolve( m , & b , & x ) )',
  'if( int e = GRBBSolve( m , & b , & x ) ; e && ( std::cerr << "CERTDBG BSolve " << e << " " << GRBgeterrormsg( GRBgetenv( m ) ) << std::endl , true ) )')
text = text.replace('if( GRBBSolve( model , & b , & x ) )',
  'if( int e = GRBBSolve( model , & b , & x ) ; e && ( std::cerr << "CERTDBG BSolve0 " << e << " " << GRBgeterrormsg( GRBgetenv( model ) ) << std::endl , true ) )')
text = "#include <iostream>\n" + text
open(p, "w").write(text)

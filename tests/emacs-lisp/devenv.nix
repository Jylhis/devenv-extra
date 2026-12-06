{
  languages.emacs-lisp = {
    enable = true;
    packageLint.enable = true;
  };

  enterTest = ''
    emacs --version
    command -v ellsp
    emacs --batch --eval "(require 'package-lint)"
  '';
}

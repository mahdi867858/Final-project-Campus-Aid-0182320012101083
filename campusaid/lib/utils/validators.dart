class Validators {
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    
    if (value.length < 8) {
      return 'Minimum 8 characters required';
    }
    
    if (!value.contains(RegExp(r'[a-z]'))) {
      return 'At least 1 lowercase letter required';
    }
    
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'At least 1 uppercase letter required';
    }
    
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'At least 1 number required';
    }
    
    if (!value.contains(RegExp(r'[@$!%*?&]'))) {
      return 'At least 1 special character required (@\$!%*?&)';
    }
    
    if (value.contains(' ')) {
      return 'No spaces allowed';
    }
    
    return null;
  }
}

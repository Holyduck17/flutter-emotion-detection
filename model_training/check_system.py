"""
Check GPU and system compatibility for AffectNet training.
Helps you understand training performance expectations.
"""

import sys
import platform
import psutil
import json

def check_python():
    """Check Python version."""
    version = sys.version_info
    print(f"✓ Python {version.major}.{version.minor}.{version.micro}")
    
    if version.major < 3 or (version.major == 3 and version.minor < 8):
        print("  ⚠️  Warning: Python 3.8+ recommended")
        return False
    return True

def check_tensorflow():
    """Check TensorFlow installation and GPU."""
    try:
        import tensorflow as tf
        print(f"✓ TensorFlow {tf.__version__}")
        
        # Check GPU
        gpus = tf.config.list_physical_devices('GPU')
        if gpus:
            print(f"✓ GPU Found: {len(gpus)} device(s)")
            for gpu in gpus:
                print(f"    - {gpu}")
            return True
        else:
            print("⚠️  No GPU detected - training will use CPU (slower)")
            print("    To enable GPU: pip install tensorflow[and-cuda]")
            return False
            
    except ImportError:
        print("✗ TensorFlow not installed")
        print("  Install: pip install tensorflow")
        return False

def check_memory():
    """Check system RAM."""
    mem = psutil.virtual_memory()
    total_gb = mem.total / (1024**3)
    available_gb = mem.available / (1024**3)
    
    print(f"✓ RAM: {total_gb:.1f}GB total, {available_gb:.1f}GB available")
    
    if total_gb < 8:
        print("  ⚠️  Warning: <8GB RAM may cause OOM (use --batch-size 16)")
    
    return available_gb > 4

def check_disk():
    """Check available disk space."""
    import shutil
    
    # Check current drive
    if sys.platform == 'win32':
        import os
        drive = os.path.splitdrive(os.getcwd())[0]
        total, used, free = shutil.disk_usage(drive)
    else:
        total, used, free = shutil.disk_usage("/")
    
    free_gb = free / (1024**3)
    print(f"✓ Disk Space: {free_gb:.1f}GB free")
    
    if free_gb < 50:
        print(f"  ⚠️  Warning: <50GB free (AffectNet needs ~800MB)")
    
    return free_gb > 5

def check_dependencies():
    """Check required packages."""
    required = {
        'numpy': 'pip install numpy',
        'cv2': 'pip install opencv-python',
        'pandas': 'pip install pandas',
        'tqdm': 'pip install tqdm',
        'sklearn': 'pip install scikit-learn',
        'PIL': 'pip install pillow',
    }
    
    print("\nDependencies:")
    all_ok = True
    
    for pkg, install_cmd in required.items():
        try:
            __import__(pkg)
            print(f"  ✓ {pkg}")
        except ImportError:
            print(f"  ✗ {pkg} - Missing!")
            print(f"    Install: {install_cmd}")
            all_ok = False
    
    return all_ok

def estimate_training_time():
    """Estimate training time."""
    try:
        import tensorflow as tf
        gpus = tf.config.list_physical_devices('GPU')
        has_gpu = len(gpus) > 0
    except:
        has_gpu = False
    
    print("\nEstimated Training Time (30 epochs on ~900K images):")
    
    if has_gpu:
        print("  GPU (NVIDIA V100): ~30-45 minutes")
        print("  GPU (NVIDIA RTX 3090): ~15-25 minutes")
        print("  GPU (AMD Radeon): ~20-40 minutes")
    else:
        print("  CPU (4-core): ~3-4 hours")
        print("  CPU (8-core): ~2-3 hours")
        print("  CPU (16-core): ~1.5-2 hours")
    
    print("\nTip: Run training overnight for CPU, or enable GPU for faster results!")

def main():
    print("="*60)
    print("AffectNet Training Environment Check")
    print("="*60)
    print()
    
    checks = [
        ("Python Version", check_python()),
        ("TensorFlow & GPU", check_tensorflow()),
        ("System RAM", check_memory()),
        ("Disk Space", check_disk()),
        ("Dependencies", check_dependencies()),
    ]
    
    print("\n" + "="*60)
    print("Summary:")
    print("="*60)
    
    passed = sum(1 for _, result in checks if result)
    total = len(checks)
    
    for name, result in checks:
        status = "✓ PASS" if result else "⚠️  WARN"
        print(f"{status:8} {name}")
    
    print(f"\nScore: {passed}/{total}")
    
    if passed == total:
        print("\n✓ Your system is ready for AffectNet training!")
    elif passed >= 3:
        print("\n✓ You can train, but may encounter issues")
        print("  See warnings above")
    else:
        print("\n✗ Your system may not be suitable")
        print("  Install missing dependencies and try again")
    
    estimate_training_time()
    
    print("\n" + "="*60)
    print("Next Steps:")
    print("="*60)
    print("""
1. Fix any warnings above
2. Download AffectNet: http://mohammadmahoor.com/affectnet-downloader/
3. Organize data: python setup_affectnet.py --input <path> --output ./affectnet_data
4. Start training: python train_affectnet.py --data ./affectnet_data --output ./affectnet_models
""")

if __name__ == "__main__":
    main()

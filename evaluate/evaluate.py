import numpy as np
from skimage import io, color
from skimage.filters import threshold_otsu
from scipy.ndimage import gaussian_filter
from skimage.metrics import structural_similarity as ssim
import pandas as pd
import multiprocessing
import glob
import os
import argparse
from pathlib import Path


def calc_stats(real_file):
    """Calculate evaluation metrics for a single image"""
    # Read real and generated images
    A = io.imread(real_file)
    B = io.imread(real_file[:-10] + 'fake_B.png')

    # Convert to grayscale
    A_gray = color.rgb2gray(A)
    B_gray = color.rgb2gray(B)

    # Calculate L1 loss
    L1 = np.linalg.norm(A_gray - B_gray, ord=1)

    # Calculate Average Precision
    Afilt = gaussian_filter(A_gray, sigma=5)
    thA = threshold_otsu(Afilt)
    Aseg = np.array(Afilt >= thA, dtype=bool).reshape(-1)
    
    Bfilt = gaussian_filter(B_gray, sigma=5).reshape(-1)
    recall_arr = np.zeros(16)
    precision_arr = np.zeros(16)
    
    # Calculate precision-recall curve using different thresholds
    for i in range(16):
        Bseg = Bfilt >= 16 * i
        TP = sum(Aseg & Bseg)
        FP = sum(~Aseg & Bseg)
        FN = sum(Aseg & ~Bseg)
        precision_arr[i] = 1 if (TP == 0 and FP == 0) else TP / (TP + FP)
        recall_arr[i] = TP / (TP + FN)
    
    # Calculate area under PR curve
    AP = sum((recall_arr[i-1] - recall_arr[i]) * precision_arr[i] for i in range(1, 16))

    # Calculate segmentation metrics
    Afilt = gaussian_filter(A_gray, sigma=5)
    Bfilt = gaussian_filter(B_gray, sigma=5)
    thB = threshold_otsu(Bfilt)
    Aseg = 255 * (Afilt >= thA).astype(np.uint8)
    Bseg = 255 * (Bfilt >= thB).astype(np.uint8)

    # IoU, Accuracy, TP/TN/FP/FN
    Aseg_flat = Aseg.reshape(-1)
    Bseg_flat = Bseg.reshape(-1)
    IoU = sum(Aseg_flat & Bseg_flat) / sum(Aseg_flat | Bseg_flat)
    TP = sum(Aseg_flat & Bseg_flat)
    TN = sum(~Aseg_flat & ~Bseg_flat)
    FP = sum(~Aseg_flat & Bseg_flat)
    FN = sum(Aseg_flat & ~Bseg_flat)
    Accuracy = (TP + TN) / (TP + TN + FP + FN)
    
    # SSIM
    SSIM = ssim(Aseg, Bseg)
    
    return [real_file, L1, AP, IoU, Accuracy, TP, TN, FP, FN, SSIM]


def save_overall_results(result, output_dir):
    """Save overall average results to res_all.csv"""
    print('\nGenerating overall average results...')
    data = {
        'L1': [], 'AP': [], 'IoU': [], 'Accuracy': [],
        'TP': [], 'TN': [], 'FP': [], 'FN': [], 'SSIM': []
    }
    
    for _, L1, AP, IoU, Accuracy, TP, TN, FP, FN, SSIM in result:
        data['L1'].append(L1)
        data['AP'].append(AP)
        data['IoU'].append(IoU)
        data['Accuracy'].append(Accuracy)
        data['TP'].append(TP)
        data['TN'].append(TN)
        data['FP'].append(FP)
        data['FN'].append(FN)
        data['SSIM'].append(SSIM)
    
    # Convert to numpy arrays and calculate derived metrics
    for key in data:
        data[key] = np.array(data[key])
    
    Precisions = data['TP'] / (data['TP'] + data['FP'])
    Recalls = data['TP'] / (data['TP'] + data['FN'])
    F1_scores = (2 * Precisions * Recalls) / (Precisions + Recalls)
    
    # Calculate average results
    df_mean = pd.DataFrame({
        'L1': [np.mean(data['L1'])],
        'AP': [np.mean(data['AP'])],
        'IoU': [np.mean(data['IoU'])],
        'Accuracy': [np.mean(data['Accuracy'])],
        'Precision': [np.mean(Precisions)],
        'Recall': [np.mean(Recalls)],
        'F1_score': [np.mean(F1_scores)],
        'SSIM': [np.mean(data['SSIM'])]
    })
    
    # Delete existing file
    output_file = Path(output_dir) / 'res_all.csv'
    if output_file.exists():
        output_file.unlink()
        print(f"Removed existing file: {output_file}")
    
    print("\n=== Overall Average Results ===")
    print(df_mean)
    df_mean.to_csv(output_file, index=False)
    print(f"Saved average results to '{output_file}'")


def save_detailed_results(result, output_dir):
    """Save detailed results to res.csv"""
    print('\nGenerating detailed results...')
    data = {
        'Filename': [], 'L1': [], 'AP': [], 'IoU': [], 'Accuracy': [],
        'TP': [], 'TN': [], 'FP': [], 'FN': [], 'SSIM': []
    }
    
    for filename, L1, AP, IoU, Accuracy, TP, TN, FP, FN, SSIM in result:
        data['Filename'].append(os.path.basename(filename))
        data['L1'].append(L1)
        data['AP'].append(AP)
        data['IoU'].append(IoU)
        data['Accuracy'].append(Accuracy)
        data['TP'].append(TP)
        data['TN'].append(TN)
        data['FP'].append(FP)
        data['FN'].append(FN)
        data['SSIM'].append(SSIM)
    
    # Convert to numpy arrays and calculate derived metrics
    TP_arr = np.array(data['TP'])
    TN_arr = np.array(data['TN'])
    FP_arr = np.array(data['FP'])
    FN_arr = np.array(data['FN'])
    
    Precisions = TP_arr / (TP_arr + FP_arr)
    Recalls = TP_arr / (TP_arr + FN_arr)
    F1_scores = (2 * Precisions * Recalls) / (Precisions + Recalls)
    
    # Build DataFrame
    df = pd.DataFrame({
        'Filename': data['Filename'],
        'L1': data['L1'],
        'AP': data['AP'],
        'IoU': data['IoU'],
        'Accuracy': data['Accuracy'],
        'Precision': Precisions,
        'Recall': Recalls,
        'F1_score': F1_scores,
        'SSIM': data['SSIM']
    })
    
    # Delete existing file
    output_file = Path(output_dir) / 'res.csv'
    if output_file.exists():
        output_file.unlink()
        print(f"Removed existing file: {output_file}")
    
    print("\n=== Individual Results (First 10 rows) ===")
    print(df.head(10))
    df.to_csv(output_file, index=False)
    print(f"Saved detailed results to '{output_file}' ({len(df)} images)")


def save_category_results(result, output_dir, categories):
    """Save category-grouped results to res_category.csv"""
    print('\nGenerating category results...')
    
    # Prepare a dictionary for each category
    cat_metrics = {
        cat: {
            'L1': [], 'AP': [], 'IoU': [], 'Accuracy': [],
            'TP': [], 'TN': [], 'FP': [], 'FN': [], 'SSIM': []
        }
        for cat in categories
    }

    # Categorize results
    for r in result:
        name, L1, AP, IoU, Accuracy, TP, TN, FP, FN, SSIM = r
        
        # Determine which category the file belongs to
        found_category = False
        basename = os.path.basename(name)
        for cat in categories:
            if basename.startswith(cat):
                cat_metrics[cat]['L1'].append(L1)
                cat_metrics[cat]['AP'].append(AP)
                cat_metrics[cat]['IoU'].append(IoU)
                cat_metrics[cat]['Accuracy'].append(Accuracy)
                cat_metrics[cat]['TP'].append(TP)
                cat_metrics[cat]['TN'].append(TN)
                cat_metrics[cat]['FP'].append(FP)
                cat_metrics[cat]['FN'].append(FN)
                cat_metrics[cat]['SSIM'].append(SSIM)
                found_category = True
                break
        
        if not found_category:
            print(f"Warning: file '{basename}' does not match any known category prefix.")

    # Prepare list to store averages for each category
    results_by_category = []

    # Calculate average for each category
    for cat in categories:
        if len(cat_metrics[cat]['L1']) == 0:
            print(f"{cat}: No images found for this category.")
            results_by_category.append({
                'Category': cat,
                'L1': None, 'AP': None, 'IoU': None, 'Accuracy': None,
                'Precision': None, 'Recall': None, 'F1_score': None, 'SSIM': None
            })
            continue
        
        # Convert to numpy arrays for calculation
        L1s = np.array(cat_metrics[cat]['L1'])
        APs = np.array(cat_metrics[cat]['AP'])
        IoUs = np.array(cat_metrics[cat]['IoU'])
        Accuracies = np.array(cat_metrics[cat]['Accuracy'])
        TPs = np.array(cat_metrics[cat]['TP'])
        TNs = np.array(cat_metrics[cat]['TN'])
        FPs = np.array(cat_metrics[cat]['FP'])
        FNs = np.array(cat_metrics[cat]['FN'])
        SSIMs = np.array(cat_metrics[cat]['SSIM'])
        
        # Avoid division by zero
        Precisions = TPs / (TPs + FPs + 1e-6)
        Recalls = TPs / (TPs + FNs + 1e-6)
        F1_scores = (2 * Precisions * Recalls) / (Precisions + Recalls + 1e-6)

        # Print average for this category
        print(f"=== Category: {cat} ===")
        print(f"L1:        {np.mean(L1s):.4f}")
        print(f"AP:        {np.mean(APs):.4f}")
        print(f"IoU:       {np.mean(IoUs):.4f}")
        print(f"Accuracy:  {np.mean(Accuracies):.4f}")
        print(f"Precision: {np.mean(Precisions):.4f}")
        print(f"Recall:    {np.mean(Recalls):.4f}")
        print(f"F1_score:  {np.mean(F1_scores):.4f}")
        print(f"SSIM:      {np.mean(SSIMs):.4f}")
        print("--------------------------\n")

        # Store in list
        results_by_category.append({
            'Category': cat,
            'L1': np.mean(L1s),
            'AP': np.mean(APs),
            'IoU': np.mean(IoUs),
            'Accuracy': np.mean(Accuracies),
            'Precision': np.mean(Precisions),
            'Recall': np.mean(Recalls),
            'F1_score': np.mean(F1_scores),
            'SSIM': np.mean(SSIMs)
        })

    # Delete existing file
    output_file = Path(output_dir) / 'res_category.csv'
    if output_file.exists():
        output_file.unlink()
        print(f"Removed existing file: {output_file}")
    
    # Convert results to DataFrame and write to CSV
    df_cat = pd.DataFrame(results_by_category)
    df_cat.to_csv(output_file, index=False)
    print(f"\n=== Category Results ===")
    print(df_cat)
    print(f"Saved category results to '{output_file}'")


def main():
    parser = argparse.ArgumentParser(description='Evaluate image generation results')
    parser.add_argument('--path', type=str, default='res/images',
                        help='Path to images folder (default: res/images)')
    parser.add_argument('--all', action='store_true',
                        help='Generate overall average results (res_all.csv)')
    parser.add_argument('--category', action='store_true',
                        help='Generate category results (res_category.csv)')
    parser.add_argument('--detailed', action='store_true',
                        help='Generate detailed results (res.csv)')
    parser.add_argument('--categories', type=str, nargs='+',
                        default=["DTGAP", "ETE", "FLG", "TCL", "TGAP", "TTGAP", "UL"],
                        help='List of category prefixes (default: DTGAP ETE FLG TCL TGAP TTGAP UL)')
    
    args = parser.parse_args()
    
    # If no output option specified, generate all results
    if not (args.all or args.category or args.detailed):
        args.all = True
        args.category = True
        args.detailed = True
    
    # Get script directory (evaluate folder)
    script_dir = Path(__file__).parent
    
    # Use provided path directly, find all real_B images
    image_path = args.path
    search_pattern = os.path.join(image_path, "*real_B*.png")
    real_Bs = sorted(glob.glob(search_pattern))
    
    print(f"Searching in: {image_path}")
    print(f"Found {len(real_Bs)} real_B images")
    
    if len(real_Bs) == 0:
        print(f"Error: No images found in '{image_path}'")
        print(f"Search pattern: {search_pattern}")
        print(f"Please make sure:")
        print(f"  1. You are running this script from the project root directory")
        print(f"  2. The test results exist in the specified path")
        print(f"  3. The images follow the naming pattern '*_real_B.png'")
        return

    # Multiprocessing parallel computation
    print('Start multiprocessing...')
    with multiprocessing.Pool(multiprocessing.cpu_count()) as pool:
        result = []
        for i, res in enumerate(pool.imap_unordered(calc_stats, real_Bs), 1):
            result.append(res)
            if i % 100 == 0 or i == len(real_Bs):
                print(f"Progress: {i}/{len(real_Bs)} ({i*100/len(real_Bs):.1f}%)")
    print('Multiprocessing done!')
    
    # Prepare output directory (save to evaluate/matrix/ folder)
    output_dir = script_dir / 'matrix'
    output_dir.mkdir(parents=True, exist_ok=True)
    
    # Generate corresponding output files based on arguments
    if args.all:
        save_overall_results(result, output_dir)
    
    if args.detailed:
        save_detailed_results(result, output_dir)
    
    if args.category:
        save_category_results(result, output_dir, args.categories)
    
    print("\n=== All tasks completed! ===")


if __name__ == "__main__":
    main()


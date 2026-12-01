import React, { useState, useEffect } from 'react';
import { CalendarDays, ChevronDown, X } from 'lucide-react';
import { getCategories } from '../services/categoryService';
import { getPaymentTypes } from '../services/paymentTypeService';
import accountService from '../services/accountService';
import * as subcategoryService from '../services/subcategoryService';
import { useParams } from 'react-router-dom';
import { logger } from '../utils/logger';
import Icon from './Icon';
import CategoryPickerModal from './CategoryPickerModal';
import SubcategoryPickerModal from './SubcategoryPickerModal';
import PaymentTypePickerModal from './PaymentTypePickerModal';
import DateTimePickerModal from './DateTimePickerModal';

const getId = (value) => (typeof value === 'string' ? value : value?._id || '');
const unwrap = (result) => result?.data ?? result;
const formatDate = (value) => {
  if (!value) return '';
  const date = new Date(`${value}T00:00:00`);
  return Number.isNaN(date.getTime()) ? '' : date.toLocaleDateString();
};

const FilterModal = ({ filters, onApply, onClose }) => {
  const [localFilters, setLocalFilters] = useState(filters);
  const [categories, setCategories] = useState([]);
  const [subcategories, setSubcategories] = useState([]);
  const [paymentTypes, setPaymentTypes] = useState([]);
  const [accounts, setAccounts] = useState([]);
  const [picker, setPicker] = useState('');
  const [subcategoryLoading, setSubcategoryLoading] = useState(false);
  const [subcategoryError, setSubcategoryError] = useState('');
  const { accountId } = useParams();

  useEffect(() => {
    const fetchOptions = async () => {
      try {
        const [categoryData, paymentTypeData] = await Promise.all([
          getCategories(accountId),
          getPaymentTypes(accountId),
        ]);
        const [categoryList, paymentTypeList] = [unwrap(categoryData), unwrap(paymentTypeData)];
        setCategories(Array.isArray(categoryList) ? categoryList : []);
        setPaymentTypes(Array.isArray(paymentTypeList) ? paymentTypeList : []);
        const accountData = await accountService.getAccounts(false);
        setAccounts(Array.isArray(accountData) ? accountData : accountData?.data || []);
      } catch (error) {
        logger.error('Error fetching transaction filter options:', error);
      }
    };
    fetchOptions();
  }, [accountId]);

  useEffect(() => {
    let active = true;
    const categoryId = getId(localFilters.categoryId);
    if (!categoryId) {
      setSubcategories([]);
      setSubcategoryLoading(false);
      setSubcategoryError('');
      return () => {
        active = false;
      };
    }

    setSubcategoryLoading(true);
    setSubcategoryError('');
    subcategoryService
      .getSubcategories(accountId, categoryId)
      .then((result) => {
        if (!active) return;
        const entries = unwrap(result);
        setSubcategories(Array.isArray(entries) ? entries : []);
      })
      .catch((error) => {
        if (!active) return;
        logger.error('Error fetching transaction filter subcategories:', error);
        setSubcategories([]);
        setSubcategoryError('Could not load subcategories. Please try selecting the category again.');
      })
      .finally(() => {
        if (active) setSubcategoryLoading(false);
      });

    return () => {
      active = false;
    };
  }, [accountId, localFilters.categoryId]);

  const selectedCategory = categories.find(
    (category) => String(category._id) === String(getId(localFilters.categoryId)),
  );
  const selectedSubcategory = subcategories.find(
    (subcategory) => String(subcategory._id) === String(getId(localFilters.subcategoryId)),
  );
  const selectedPaymentType = paymentTypes.find(
    (paymentType) => String(paymentType._id) === String(localFilters.paymentTypeId || ''),
  );
  const selectedCreditCard = accounts.find(
    (account) => `credit-card:${account._id}` === localFilters.paymentTypeId,
  );

  const handleCategorySelect = (category) => {
    setLocalFilters((current) => ({
      ...current,
      categoryId: category._id,
      subcategoryId: '',
    }));
  };

  const handleApply = () => {
    onApply(localFilters);
    onClose();
  };

  const handleReset = () => {
    const resetFilters = {
      type: '',
      categoryId: '',
      subcategoryId: '',
      paymentTypeId: '',
      startDate: '',
      endDate: '',
      minAmount: '',
      maxAmount: '',
    };
    setLocalFilters(resetFilters);
  };

  return (
    <>
      <div
        className='fixed inset-0 z-[1030] flex items-center justify-center bg-black/40 p-4'
        onMouseDown={(event) => {
          if (event.target === event.currentTarget) onClose();
        }}
      >
        <div className='max-h-[90vh] w-full max-w-md overflow-y-auto rounded-card bg-white p-6 shadow-card' onClick={(event) => event.stopPropagation()}>
          <div className='mb-4 flex items-center justify-between'>
            <h2 className='text-lg font-semibold'>Filter Transactions</h2>
            <button type='button' className='rounded-md p-2 hover:bg-gray-100' onClick={onClose} aria-label='Close filters'>
              <X size={24} />
            </button>
          </div>

          <div className='space-y-4'>
            <div>
              <label className='mb-1 block text-sm font-medium'>Type</label>
              <select
                value={localFilters.type}
                onChange={(event) => setLocalFilters({ ...localFilters, type: event.target.value })}
                className='input'
              >
                <option value=''>All</option>
                <option value='expense'>Expense</option>
                <option value='income'>Income</option>
                <option value='transfer-out'>Transfer (all)</option>
              </select>
            </div>

            <div>
              <label className='mb-1 block text-sm font-medium'>Category</label>
              <button type='button' className='flex min-h-[3rem] w-full items-center gap-2 rounded-lg border border-gray-300 bg-white px-3 py-2 text-left' onClick={() => setPicker('category')} aria-haspopup='dialog'>
                <Icon name={selectedCategory?.icon || 'tag'} size={18} />
                <span className='flex-1 truncate'>{selectedCategory?.name || 'All categories'}</span>
                <ChevronDown size={16} className='text-gray-400' />
              </button>
            </div>

            <div>
              <label className='mb-1 block text-sm font-medium'>Subcategory</label>
              <button type='button' disabled={!getId(localFilters.categoryId) || subcategoryLoading} className='flex min-h-[3rem] w-full items-center gap-2 rounded-lg border border-gray-300 bg-white px-3 py-2 text-left disabled:opacity-60' onClick={() => setPicker('subcategory')} aria-haspopup='dialog'>
                <Icon name={selectedSubcategory?.icon || 'tag'} size={18} />
                <span className='flex-1 truncate'>{selectedSubcategory?.name || (getId(localFilters.categoryId) ? 'All subcategories' : 'Select a category first')}</span>
                <ChevronDown size={16} className='text-gray-400' />
              </button>
              {subcategoryLoading && <p className='mt-1 text-xs text-gray-500'>Loading subcategories...</p>}
              {subcategoryError && <p className='mt-1 text-xs text-red-600' role='alert'>{subcategoryError}</p>}
            </div>

            <div>
              <label className='mb-1 block text-sm font-medium'>Payment Method</label>
              <button type='button' className='flex min-h-[3rem] w-full items-center gap-2 rounded-lg border border-gray-300 bg-white px-3 py-2 text-left' onClick={() => setPicker('paymentType')} aria-haspopup='dialog'>
                <Icon name={selectedCreditCard?.icon || selectedPaymentType?.icon || 'card'} size={18} />
                <span className='flex-1 truncate'>{selectedCreditCard?.name || selectedPaymentType?.name || 'All payment methods'}</span>
                <ChevronDown size={16} className='text-gray-400' />
              </button>
            </div>

            <div className='grid grid-cols-2 gap-4'>
              <div>
                <label className='mb-1 block text-sm font-medium'>Start Date</label>
                <div className='flex gap-1'>
                  <button type='button' className='flex min-h-[3rem] min-w-0 flex-1 items-center justify-between gap-2 rounded-lg border border-gray-300 bg-white px-3 py-2 text-left' onClick={() => setPicker('startDate')} aria-haspopup='dialog'>
                    <span className='truncate'>{formatDate(localFilters.startDate) || 'Any date'}</span>
                    <CalendarDays size={17} className='shrink-0 text-gray-400' />
                  </button>
                  {localFilters.startDate && (
                    <button type='button' className='rounded-lg px-2 text-gray-500 hover:bg-gray-100' onClick={() => setLocalFilters((current) => ({ ...current, startDate: '' }))} aria-label='Clear start date'>
                      <X size={17} />
                    </button>
                  )}
                </div>
              </div>
              <div>
                <label className='mb-1 block text-sm font-medium'>End Date</label>
                <div className='flex gap-1'>
                  <button type='button' className='flex min-h-[3rem] min-w-0 flex-1 items-center justify-between gap-2 rounded-lg border border-gray-300 bg-white px-3 py-2 text-left' onClick={() => setPicker('endDate')} aria-haspopup='dialog'>
                    <span className='truncate'>{formatDate(localFilters.endDate) || 'Any date'}</span>
                    <CalendarDays size={17} className='shrink-0 text-gray-400' />
                  </button>
                  {localFilters.endDate && (
                    <button type='button' className='rounded-lg px-2 text-gray-500 hover:bg-gray-100' onClick={() => setLocalFilters((current) => ({ ...current, endDate: '' }))} aria-label='Clear end date'>
                      <X size={17} />
                    </button>
                  )}
                </div>
              </div>
            </div>

            <div className='grid grid-cols-2 gap-4'>
              <div>
                <label className='mb-1 block text-sm font-medium'>Min Amount</label>
                <input
                  type='number'
                  value={localFilters.minAmount}
                  onChange={(event) => setLocalFilters({ ...localFilters, minAmount: event.target.value })}
                  placeholder='0'
                  className='input'
                />
              </div>
              <div>
                <label className='mb-1 block text-sm font-medium'>Max Amount</label>
                <input
                  type='number'
                  value={localFilters.maxAmount}
                  onChange={(event) => setLocalFilters({ ...localFilters, maxAmount: event.target.value })}
                  placeholder='10000'
                  className='input'
                />
              </div>
            </div>
          </div>

          <div className='mt-6 flex justify-end gap-3'>
            <button type='button' className='btn btn-outline' onClick={handleReset}>
              Reset
            </button>
            <button type='button' className='btn btn-primary' onClick={handleApply}>
              Apply Filters
            </button>
          </div>
        </div>
      </div>
      {picker === 'category' && (
        <CategoryPickerModal
          categories={categories}
          selectedId={getId(localFilters.categoryId)}
          onSelect={handleCategorySelect}
          onClear={() => setLocalFilters((current) => ({ ...current, categoryId: '', subcategoryId: '' }))}
          onClose={() => setPicker('')}
          showTypeSections
        />
      )}
      {picker === 'subcategory' && (
        <SubcategoryPickerModal
          category={selectedCategory}
          subcategories={subcategories}
          selectedId={getId(localFilters.subcategoryId)}
          loading={subcategoryLoading}
          error={subcategoryError}
          onSelect={(subcategory) => setLocalFilters((current) => ({ ...current, subcategoryId: subcategory._id }))}
          onClear={() => setLocalFilters((current) => ({ ...current, subcategoryId: '' }))}
          onClose={() => setPicker('')}
        />
      )}
      {picker === 'paymentType' && (
        <PaymentTypePickerModal
          paymentTypes={paymentTypes}
          creditCards={accounts.filter((account) => account.type === 'CREDIT_CARD')}
          selectedValue={localFilters.paymentTypeId}
          onSelect={(value) => setLocalFilters((current) => ({ ...current, paymentTypeId: value }))}
          onClear={() => setLocalFilters((current) => ({ ...current, paymentTypeId: '' }))}
          onClose={() => setPicker('')}
        />
      )}
      {(picker === 'startDate' || picker === 'endDate') && (
        <DateTimePickerModal
          initialValue={localFilters[picker] ? `${localFilters[picker]}T00:00` : ''}
          dateOnly
          onApply={(date) => {
            setLocalFilters((current) => ({ ...current, [picker]: date.slice(0, 10) }));
            setPicker('');
          }}
          onClose={() => setPicker('')}
        />
      )}
    </>
  );
};

export default FilterModal;

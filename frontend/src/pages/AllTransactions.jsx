import React, { useState, useEffect, useMemo, useRef } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import {
  Search,
  Filter,
  X,
  FileDown,
  FileSpreadsheet,
  Trash2,
  ArrowRightLeft,
} from 'lucide-react';
import { jsPDF } from 'jspdf';
import autoTable from 'jspdf-autotable';
import api from '../services/api';
import TransactionCard from '../components/TransactionCard';
import TransactionDeleteModal from '../components/TransactionDeleteModal';
import FilterModal from '../components/FilterModal';
import CsvImportPanel from '../components/CsvImportPanel';
import Layout from '../components/layout/Layout';
import { logger } from '../utils/logger';
import * as transactionService from '../services/transactionService';
import { getUserFriendlyMessage } from '../utils/errorHandler';
import { filterAndSortTransactions } from '../utils/transactionList';
import {
  downloadCsvContent,
  getTransactionExportRows,
  getTransactionExportTotals,
  transactionsToCsv,
} from '../utils/csv';

const getExportFilename = (extension) =>
  `expense-manager-${new Date().toISOString().slice(0, 10)}.${extension}`;

const buildTransactionsPdf = (transactions) => {
  const doc = new jsPDF({ orientation: 'landscape' });
  const rows = getTransactionExportRows(transactions);
  const exportedAt = new Date().toLocaleString();
  const totals = getTransactionExportTotals(rows);
  const formattedTotals = {
    income: totals.income.toFixed(2),
    expense: totals.expense.toFixed(2),
    net: totals.net.toFixed(2),
  };
  const previewRows = rows.map((row) => ({
    date: row.date ? new Date(row.date).toLocaleDateString() : '',
    type: row.type,
    amount: row.amount.toFixed(2),
    category: row.category,
    subcategory: row.subcategory,
    paymentType: row.paymentType,
    description: row.description,
    notes: row.notes,
  }));
  doc.setFontSize(18);
  doc.text('All Transactions', 14, 16);
  doc.setFontSize(10);
  doc.text(
    `${rows.length} transaction${rows.length === 1 ? '' : 's'} | Exported ${exportedAt}`,
    14,
    23,
  );
  autoTable(doc, {
    startY: 29,
    head: [
      [
        'Date',
        'Type',
        'Amount',
        'Category',
        'Subcategory',
        'Payment method',
        'Description',
        'Notes',
      ],
    ],
    body: previewRows.map((row) => [
      row.date,
      row.type,
      row.amount,
      row.category,
      row.subcategory,
      row.paymentType,
      row.description,
      row.notes,
    ]),
    foot: [
      ['Total income', '', formattedTotals.income, '', '', '', '', ''],
      ['Total expense', '', formattedTotals.expense, '', '', '', '', ''],
      ['Net amount', '', formattedTotals.net, '', '', '', '', ''],
    ],
    showFoot: 'lastPage',
    styles: { fontSize: 7, cellPadding: 2, overflow: 'linebreak' },
    headStyles: { fillColor: [79, 70, 229] },
    footStyles: { fillColor: [238, 242, 255], textColor: [31, 41, 55], fontStyle: 'bold' },
    columnStyles: {
      0: { cellWidth: 23 },
      1: { cellWidth: 20 },
      2: { cellWidth: 22, halign: 'right' },
      3: { cellWidth: 28 },
      4: { cellWidth: 28 },
      5: { cellWidth: 28 },
      6: { cellWidth: 48 },
      7: { cellWidth: 'auto' },
    },
    didDrawPage: () => {
      const pageCount = doc.getNumberOfPages();
      doc.setFontSize(8);
      doc.text(
        `Page ${pageCount}`,
        doc.internal.pageSize.getWidth() - 14,
        doc.internal.pageSize.getHeight() - 7,
        { align: 'right' },
      );
    },
  });
  return {
    blob: doc.output('blob'),
    exportedAt,
    previewRows,
    totals: formattedTotals,
  };
};

const AllTransactions = () => {
  const navigate = useNavigate();
  const { accountId } = useParams();
  const [transactions, setTransactions] = useState([]);
  const [searchTerm, setSearchTerm] = useState('');
  const [sortOrder, setSortOrder] = useState('date-desc');
  const [showFilters, setShowFilters] = useState(false);
  const [filters, setFilters] = useState({
    type: '',
    categoryId: '',
    subcategoryId: '',
    paymentTypeId: '',
    startDate: '',
    endDate: '',
    minAmount: '',
    maxAmount: '',
  });
  const [loading, setLoading] = useState(true);
  const [exportError, setExportError] = useState('');
  const [exportPreview, setExportPreview] = useState(null);
  const [selectedTransactionIds, setSelectedTransactionIds] = useState([]);
  const [showDeleteModal, setShowDeleteModal] = useState(false);
  const [isDeleting, setIsDeleting] = useState(false);
  const [deleteError, setDeleteError] = useState('');
  const selectAllRef = useRef(null);

  useEffect(() => {
    setSelectedTransactionIds([]);
    setDeleteError('');
    fetchTransactions();
  }, [accountId]);

  const fetchTransactions = async () => {
    try {
      setLoading(true);
      const response = await api.get(`/account/${accountId}/transactions`, {
        params: { limit: 1000 },
      });
      setTransactions(response.data);
    } catch (error) {
      logger.error('Error fetching transactions:', error);
    } finally {
      setLoading(false);
    }
  };

  const filteredTransactions = useMemo(
    () => filterAndSortTransactions({ transactions, searchTerm, filters, sortOrder }),
    [transactions, searchTerm, filters, sortOrder],
  );
  const allFilteredSelected =
    filteredTransactions.length > 0 &&
    filteredTransactions.every((transaction) =>
      selectedTransactionIds.includes(transaction._id),
    );
  const someFilteredSelected = filteredTransactions.some((transaction) =>
    selectedTransactionIds.includes(transaction._id),
  );

  useEffect(() => {
    if (selectAllRef.current) {
      selectAllRef.current.indeterminate = someFilteredSelected && !allFilteredSelected;
    }
  }, [someFilteredSelected, allFilteredSelected]);

  const clearFilters = () => {
    setFilters({
      type: '',
      categoryId: '',
      subcategoryId: '',
      paymentTypeId: '',
      startDate: '',
      endDate: '',
      minAmount: '',
      maxAmount: '',
    });
    setSearchTerm('');
  };

  const toggleTransactionSelection = (transactionId) => {
    setSelectedTransactionIds((selectedIds) =>
      selectedIds.includes(transactionId)
        ? selectedIds.filter((id) => id !== transactionId)
        : [...selectedIds, transactionId],
    );
    setDeleteError('');
  };

  const toggleFilteredTransactionSelection = () => {
    const filteredIds = new Set(filteredTransactions.map((transaction) => transaction._id));
    setSelectedTransactionIds((selectedIds) =>
      allFilteredSelected
        ? selectedIds.filter((id) => !filteredIds.has(id))
        : [...new Set([...selectedIds, ...filteredIds])],
    );
    setDeleteError('');
  };

  const confirmDeleteSelected = async () => {
    setIsDeleting(true);
    setDeleteError('');
    const deletedIds = [];
    const failures = [];

    for (const transactionId of selectedTransactionIds) {
      try {
        await transactionService.deleteTransaction(accountId, transactionId);
        deletedIds.push(transactionId);
      } catch (error) {
        failures.push(error);
      }
    }

    setTransactions((currentTransactions) =>
      currentTransactions.filter((transaction) => !deletedIds.includes(transaction._id)),
    );
    setSelectedTransactionIds((currentIds) => currentIds.filter((id) => !deletedIds.includes(id)));
    setIsDeleting(false);

    if (failures.length > 0) {
      logger.error('Error deleting selected transactions:', failures[0]);
      setDeleteError(
        failures.length === selectedTransactionIds.length
          ? getUserFriendlyMessage(failures[0])
          : `${deletedIds.length} transaction${deletedIds.length === 1 ? '' : 's'} deleted; ${failures.length} could not be deleted.`,
      );
      setShowDeleteModal(false);
      return;
    }

    setShowDeleteModal(false);
  };

  const handlePdfPreview = () => {
    try {
      setExportError('');
      setExportPreview({
        type: 'pdf',
        ...buildTransactionsPdf(filteredTransactions),
        filename: getExportFilename('pdf'),
        csvContent: transactionsToCsv(filteredTransactions),
        csvFilename: getExportFilename('csv'),
      });
    } catch (error) {
      logger.error('Error previewing filtered transactions as PDF:', error);
      setExportError('Could not preview transactions as PDF.');
    }
  };

  const closeExportPreview = () => {
    setExportPreview(null);
  };

  const downloadExportFile = (format) => {
    try {
      setExportError('');
      if (format === 'csv') {
        downloadCsvContent(exportPreview.csvContent, exportPreview.csvFilename);
      } else {
        const url = URL.createObjectURL(exportPreview.blob);
        try {
          const link = document.createElement('a');
          link.href = url;
          link.download = exportPreview.filename;
          document.body.appendChild(link);
          link.click();
          link.remove();
        } finally {
          window.setTimeout(() => URL.revokeObjectURL(url), 1000);
        }
      }
    } catch (error) {
      logger.error(`Error downloading transaction ${format} export:`, error);
      setExportError(`Could not download the ${format.toUpperCase()} export.`);
    }
  };

  const activeFilterCount = Object.values(filters).filter((v) => v !== '').length;

  return (
    <Layout>
    <div className='min-h-screen p-6 text-gray-800'>
    <header className='flex items-center gap-4 mb-4'>
      <h1 className='text-2xl font-semibold'>All Transactions</h1>
    </header>

      <div className='flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-4'>
        <div className='flex items-center gap-3 bg-white border rounded px-3 py-2 shadow-sm w-full max-w-xl'>
          <Search size={20} />
          <input
            type='text'
            placeholder='Search transactions...'
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            className='w-full outline-none'
          />
        </div>

        <div className='flex flex-wrap items-center gap-2'>
          <label className='sr-only' htmlFor='transaction-sort'>
            Sort transactions
          </label>
          <select
            id='transaction-sort'
            value={sortOrder}
            onChange={(event) => setSortOrder(event.target.value)}
            className='border rounded px-3 py-2 bg-white'
          >
            <option value='date-desc'>Newest first</option>
            <option value='date-asc'>Oldest first</option>
            <option value='amount-desc'>Amount: high to low</option>
            <option value='amount-asc'>Amount: low to high</option>
          </select>
          <button
            className='inline-flex items-center gap-2 bg-white border px-3 py-2 rounded hover:shadow'
            onClick={() => setShowFilters(true)}
          >
            <Filter size={20} />
            Filters
            {activeFilterCount > 0 && (
              <span className='ml-2 inline-flex items-center justify-center bg-indigo-600 text-white text-xs px-2 py-0.5 rounded'>
                {activeFilterCount}
              </span>
            )}
          </button>
          <button
            className='inline-flex items-center gap-2 bg-white border px-3 py-2 rounded hover:shadow disabled:opacity-50'
            onClick={handlePdfPreview}
            disabled={loading || filteredTransactions.length === 0}
            title='Preview the currently displayed transactions as PDF'
          >
            <FileDown size={18} />
            Preview PDF
          </button>
        </div>
      </div>

      {selectedTransactionIds.length > 0 && (
        <div className='mb-4 flex flex-wrap items-center gap-2 rounded border border-indigo-200 bg-indigo-50 p-3'>
          <span className='mr-2 text-sm font-medium text-indigo-900'>
            {selectedTransactionIds.length} selected
          </span>
          <button
            type='button'
            className='inline-flex items-center gap-2 rounded bg-red-600 px-3 py-2 text-sm text-white hover:bg-red-700'
            onClick={() => setShowDeleteModal(true)}
          >
            <Trash2 size={16} />
            Delete
          </button>
          {/* <button
            type='button'
            className='inline-flex items-center gap-2 rounded border border-gray-300 bg-white px-3 py-2 text-sm text-gray-500'
            disabled
            title='Move transactions will be available later'
          >
            <ArrowRightLeft size={16} />
            Move
          </button> */}
          <button
            type='button'
            className='ml-auto text-sm text-indigo-700 hover:underline'
            onClick={() => setSelectedTransactionIds([])}
          >
            Clear selection
          </button>
        </div>
      )}

      {deleteError && (
        <p className='mb-3 text-sm text-red-700' role='alert'>
          {deleteError}
        </p>
      )}

      {exportError && (
        <p className='text-sm text-red-700 mb-3' role='alert'>
          {exportError}
        </p>
      )}

      {activeFilterCount > 0 && (
        <div className='flex items-center justify-between mb-3'>
          <span className='text-sm text-gray-600'>Active Filters:</span>
          <button
            className='inline-flex items-center gap-2 text-sm text-gray-600'
            onClick={clearFilters}
          >
            <X size={16} />
            Clear All
          </button>
        </div>
      )}

      <div className='mb-3 flex flex-wrap items-center justify-between gap-3 text-sm text-gray-600'>
        <label className='inline-flex items-center gap-2'>
          <input
            ref={selectAllRef}
            type='checkbox'
            checked={allFilteredSelected}
            onChange={toggleFilteredTransactionSelection}
            disabled={loading || filteredTransactions.length === 0}
            className='h-4 w-4 accent-indigo-600'
          />
          Select All
        </label>
        <span>
          {filteredTransactions.length} transactions found · exports include the current results
        </span>
      </div>

      {loading ? (
        <div className='text-center text-gray-500'>Loading...</div>
      ) : filteredTransactions.length === 0 ? (
        <div className='text-center text-gray-500'>No transactions found</div>
      ) : (
        <div className='space-y-3'>
          {filteredTransactions.map((transaction) => (
            <TransactionCard
              key={transaction._id}
              transaction={transaction}
              selected={selectedTransactionIds.includes(transaction._id)}
              onSelect={toggleTransactionSelection}
              onClick={() => navigate(`/accounts/${accountId}/transaction/${transaction._id}`)}
            />
          ))}
        </div>
      )}

      <CsvImportPanel
        key={accountId}
        accountId={accountId}
        onImportComplete={fetchTransactions}
      />

      {showFilters && (
        <FilterModal filters={filters} onApply={setFilters} onClose={() => setShowFilters(false)} />
      )}
      <TransactionDeleteModal
        isOpen={showDeleteModal}
        transactionCount={selectedTransactionIds.length}
        isDeleting={isDeleting}
        onCancel={() => setShowDeleteModal(false)}
        onConfirm={confirmDeleteSelected}
      />
      {exportPreview && (
        <div
          className='fixed inset-0 z-[1100] flex items-center justify-center bg-black/50 p-2 sm:p-4'
          onMouseDown={(event) => {
            if (event.target === event.currentTarget) closeExportPreview();
          }}
        >
          <section
            role='dialog'
            aria-modal='true'
            aria-labelledby='transaction-export-preview-title'
            className='flex h-[calc(100dvh-1rem)] max-h-[calc(100dvh-1rem)] w-full max-w-6xl flex-col rounded-lg bg-white p-3 text-gray-900 shadow-xl sm:h-[85vh] sm:max-h-[calc(100dvh-2rem)] sm:rounded-xl sm:p-5'
          >
            <header className='mb-3 flex items-center justify-between gap-3 sm:mb-4 sm:gap-4'>
              <h2 id='transaction-export-preview-title' className='text-lg font-semibold'>
                {exportPreview.type.toUpperCase()} Preview
              </h2>
              <button
                type='button'
                className='rounded-lg p-2 text-gray-500 hover:bg-gray-100'
                onClick={closeExportPreview}
                aria-label='Close export preview'
              >
                <X size={20} />
              </button>
            </header>
            <div className='min-h-0 flex-1 overflow-auto rounded-lg bg-gray-100 p-2 sm:p-4 lg:p-6'>
              <article className='mx-auto w-full min-w-0 max-w-5xl bg-white p-3 text-gray-900 shadow-sm sm:p-6 lg:p-8'>
                <h3 className='text-xl font-semibold'>All Transactions</h3>
                <p className='mb-4 mt-1 text-xs text-gray-600 sm:mb-6 sm:text-sm'>
                  {exportPreview.previewRows.length} transaction{exportPreview.previewRows.length === 1 ? '' : 's'} | Exported {exportPreview.exportedAt}
                </p>
                <div className='space-y-3 lg:hidden'>
                  {exportPreview.previewRows.map((row, index) => {
                    const details = [
                      ['Category', row.category],
                      ['Subcategory', row.subcategory],
                      ['Payment method', row.paymentType],
                      ['Notes', row.notes],
                    ].filter(([, value]) => value);

                    return (
                      <div
                        key={`${row.date}-${index}`}
                        className='rounded-lg border border-gray-200 bg-white p-3'
                      >
                        <div className='flex items-start justify-between gap-3'>
                          <div className='min-w-0'>
                            <p className='break-words text-sm font-semibold text-gray-900'>
                              {row.description || row.category || 'Transaction'}
                            </p>
                            <p className='mt-1 text-xs capitalize text-gray-500'>
                              {row.date} · {row.type}
                            </p>
                          </div>
                          <span className='shrink-0 text-sm font-semibold text-gray-900'>
                            {row.amount}
                          </span>
                        </div>
                        {details.length > 0 && (
                          <dl className='mt-3 grid grid-cols-2 gap-x-3 gap-y-2 border-t border-gray-100 pt-3'>
                            {details.map(([label, value]) => (
                              <div key={label} className='min-w-0'>
                                <dt className='text-[10px] font-semibold uppercase tracking-wide text-gray-400'>
                                  {label}
                                </dt>
                                <dd className='mt-0.5 break-words text-xs text-gray-700'>
                                  {value}
                                </dd>
                              </div>
                            ))}
                          </dl>
                        )}
                      </div>
                    );
                  })}
                </div>
                <div className='mt-4 grid grid-cols-1 gap-2 sm:grid-cols-3 lg:hidden'>
                  {[
                    ['Total income', exportPreview.totals.income],
                    ['Total expense', exportPreview.totals.expense],
                    ['Net amount', exportPreview.totals.net],
                  ].map(([label, amount]) => (
                    <div key={label} className='rounded-lg border border-indigo-100 bg-indigo-50 p-3'>
                      <p className='text-xs font-medium text-gray-600'>{label}</p>
                      <p className='mt-1 text-sm font-semibold text-gray-900'>{amount}</p>
                    </div>
                  ))}
                </div>
                <div className='hidden overflow-x-auto lg:block'>
                  <table className='w-full min-w-[900px] table-fixed border-collapse text-xs'>
                    <thead>
                      <tr className='bg-indigo-600 text-left text-white'>
                        {[
                          'Date',
                          'Type',
                          'Amount',
                          'Category',
                          'Subcategory',
                          'Payment method',
                          'Description',
                          'Notes',
                        ].map((heading) => (
                          <th
                            key={heading}
                            className='border border-gray-200 px-2 py-2 font-semibold'
                          >
                            {heading}
                          </th>
                        ))}
                      </tr>
                    </thead>
                    <tbody>
                      {exportPreview.previewRows.map((row, index) => (
                        <tr
                          key={`${row.date}-${index}`}
                          className={index % 2 ? 'bg-gray-50' : 'bg-white'}
                        >
                          {[
                            row.date,
                            row.type,
                            row.amount,
                            row.category,
                            row.subcategory,
                            row.paymentType,
                            row.description,
                            row.notes,
                          ].map((cell, cellIndex) => (
                            <td
                              key={cellIndex}
                              className='break-words border border-gray-200 px-2 py-2'
                            >
                              {cellIndex === 2 ? (
                                <span className='block text-right'>{cell}</span>
                              ) : (
                                cell
                              )}
                            </td>
                          ))}
                        </tr>
                      ))}
                    </tbody>
                    <tfoot>
                      {[
                        ['Total income', exportPreview.totals.income],
                        ['Total expense', exportPreview.totals.expense],
                        ['Net amount', exportPreview.totals.net],
                      ].map(([label, amount]) => (
                        <tr key={label} className='bg-indigo-50 font-semibold'>
                          <td colSpan={2} className='border border-gray-200 px-2 py-2'>
                            {label}
                          </td>
                          <td className='border border-gray-200 px-2 py-2 text-right'>
                            {amount}
                          </td>
                          <td colSpan={5} className='border border-gray-200 px-2 py-2' />
                        </tr>
                      ))}
                    </tfoot>
                  </table>
                </div>
              </article>
            </div>
            {exportError && (
              <p className='mt-3 text-sm text-red-700' role='alert'>
                {exportError}
              </p>
            )}
            <footer className='mt-3 flex flex-col-reverse gap-2 sm:mt-4 sm:flex-row sm:justify-end sm:gap-3'>
              <button
                type='button'
                className='btn btn-outline w-full sm:w-auto'
                onClick={closeExportPreview}
              >
                Close
              </button>
              <button
                type='button'
                className='btn btn-outline w-full sm:w-auto'
                onClick={() => downloadExportFile('csv')}
              >
                <FileSpreadsheet size={17} className='mr-2 inline' />
                Download CSV
              </button>
              <button
                type='button'
                className='btn btn-primary w-full sm:w-auto'
                onClick={() => downloadExportFile('pdf')}
              >
                <FileDown size={17} className='mr-2 inline' />
                Download PDF
              </button>
            </footer>
          </section>
        </div>
      )}
    </div>
    </Layout>
  );
};

export default AllTransactions;
